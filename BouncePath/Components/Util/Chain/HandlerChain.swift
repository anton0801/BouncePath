import Foundation
import Combine
import AppsFlyerLib

struct HandlerContext {
    let stateBox: CourtStateHolder
    let container: DependencyContainer
}

// MARK: - Handler Verdict

enum HandlerVerdict {
    case passOn
    case handled
    case settle(BounceOutcome)
    case fault(BounceError)
}

class BaseHandler {
    
    var next: BaseHandler?
    let label: String
    
    init(label: String) {
        self.label = label
    }
    
    @discardableResult
    func linkTo(_ handler: BaseHandler) -> BaseHandler {
        self.next = handler
        return handler
    }
    
    func process(_ context: HandlerContext) async -> HandlerVerdict {
        return .passOn
    }
    
    func dispatch(_ context: HandlerContext) async -> HandlerVerdict {
        let verdict = await process(context)
        
        switch verdict {
        case .passOn:
            if let next = next {
                return await next.dispatch(context)
            }
            return .passOn
        case .handled:
            if let next = next {
                return await next.dispatch(context)
            }
            return .handled
        case .settle, .fault:
            return verdict
        }
    }
}

final class PushShortCircuitHandler: BaseHandler {
    
    init() {
        super.init(label: "pushShortCircuit")
    }
    
    override func process(_ context: HandlerContext) async -> HandlerVerdict {
        guard let tempURL = UserDefaults.standard.string(forKey: CourtLegacy.pushURL),
              !tempURL.isEmpty else {
            return .passOn
        }
        
        let needsConsent = context.stateBox.value.consentRipe
        
        context.stateBox.value.courtURL = tempURL
        context.stateBox.value.courtMode = "Active"
        context.stateBox.value.firstServe = false
        context.stateBox.value.primed = true
        
        let record = context.stateBox.value.toRecord()
        context.container.vault.stash(record)
        context.container.vault.stashCourt(url: tempURL, mode: "Active")
        context.container.vault.markPrimed()
        UserDefaults.standard.removeObject(forKey: CourtLegacy.pushURL)
        
        return .settle(needsConsent ? .requestConsent : .enterCourt)
    }
}

final class VoltageInspectionHandler: BaseHandler {
    
    init() {
        super.init(label: "voltageInspection")
    }
    
    override func process(_ context: HandlerContext) async -> HandlerVerdict {
        guard context.stateBox.value.pelletsReady else {
            return .passOn
        }
        
        do {
            let valid = try await context.container.inspector.inspect()
            if !valid {
                return .fault(BounceError(.verificationBlunted, trail: ["chain.voltage.false"]))
            }
            return .handled
        } catch let err as BounceError {
            return .fault(err.appending("chain.voltage"))
        } catch {
            return .fault(BounceError(.verificationBlunted, trail: ["chain.voltage.system"]))
        }
    }
}

final class OrganicRefetchHandler: BaseHandler {
    
    init() {
        super.init(label: "organicRefetch")
    }
    
    override func process(_ context: HandlerContext) async -> HandlerVerdict {
        let snap = context.stateBox.value
        
        let shouldRefetch = snap.organicLane && snap.firstServe && !snap.organicVisited
        
        guard shouldRefetch else {
            return .passOn
        }
        
        context.stateBox.value.organicVisited = true
        
        try? await Task.sleep(nanoseconds: 5_000_000_000)
        
        guard !context.stateBox.value.primed else {
            return .passOn
        }
        
        let deviceID = AppsFlyerLib.shared().getAppsFlyerUID()
        
        do {
            var fetched = try await context.container.attribution.fetch(deviceID: deviceID)
            
            for (k, v) in context.stateBox.value.serves {
                if fetched[k] == nil {
                    fetched[k] = v
                }
            }
            
            let mapped = fetched.mapValues { "\($0)" }
            context.stateBox.value.pellets = mapped
            
            let record = context.stateBox.value.toRecord()
            context.container.vault.stash(record)
        } catch {
        }
        
        return .handled
    }
}

final class CourtFinderHandler: BaseHandler {
    
    init() {
        super.init(label: "courtFinder")
    }
    
    override func process(_ context: HandlerContext) async -> HandlerVerdict {
        guard context.stateBox.value.pelletsReady else {
            return .passOn
        }
        
        let seed = context.stateBox.value.pellets.mapValues { $0 as Any }
        
        do {
            let url = try await context.container.finder.locate(seed: seed)
            
            let needsConsent = context.stateBox.value.consentRipe
            
            context.stateBox.value.courtURL = url
            context.stateBox.value.courtMode = "Active"
            context.stateBox.value.firstServe = false
            context.stateBox.value.primed = true
            
            let record = context.stateBox.value.toRecord()
            context.container.vault.stash(record)
            context.container.vault.stashCourt(url: url, mode: "Active")
            context.container.vault.markPrimed()
            UserDefaults.standard.removeObject(forKey: CourtLegacy.pushURL)
            
            return .settle(needsConsent ? .requestConsent : .enterCourt)
        } catch let err as BounceError {
            return .fault(err.appending("chain.finder"))
        } catch {
            return .fault(BounceError(.wireBouncedOff, trail: ["chain.finder.system"]))
        }
    }
}

@MainActor
final class ChainCoordinator {
    
    let stateBox: CourtStateHolder
    
    private let outcomeSubject = PassthroughSubject<BounceOutcome, Never>()
    var outcomePublisher: AnyPublisher<BounceOutcome, Never> {
        outcomeSubject.eraseToAnyPublisher()
    }
    
    private var sequenceCompleted: Bool = false
    
    private let container: DependencyContainer
    
    init(container: DependencyContainer) {
        self.container = container
        self.stateBox = Box(CourtSnapshot())
    }
    
    func warmUp() {
        let record = container.vault.defrost()
        stateBox.value = CourtSnapshot.hydrate(from: record)
    }
    
    func ingestPellets(_ raw: [String: Any]) {
        let mapped = raw.mapValues { "\($0)" }
        stateBox.value.pellets = mapped
        let record = stateBox.value.toRecord()
        container.vault.stash(record)
    }
    
    func ingestServes(_ raw: [String: Any]) {
        let mapped = raw.mapValues { "\($0)" }
        stateBox.value.serves = mapped
        let record = stateBox.value.toRecord()
        container.vault.stash(record)
    }
    
    func bounce() async {
        guard !sequenceCompleted else { return }
        
        let push = PushShortCircuitHandler()
        let voltage = VoltageInspectionHandler()
        let organic = OrganicRefetchHandler()
        let finder = CourtFinderHandler()
        
        push.linkTo(voltage).linkTo(organic).linkTo(finder)
        
        let context = HandlerContext(stateBox: stateBox, container: container)
        let verdict = await push.dispatch(context)
        
        switch verdict {
        case .settle(let outcome):
            sequenceCompleted = true
            outcomeSubject.send(outcome)
        case .fault(let err):
            sequenceCompleted = true
            outcomeSubject.send(.returnToLobby)
        case .passOn, .handled:
            break
        }
    }
    
    func acceptConsent(callback: @escaping () -> Void) {
        let priorLocked = stateBox.value.consentLocked
        let priorBlocked = stateBox.value.consentBlocked
        
        container.consenter.request { [weak self] granted in
            guard let self = self else { return }
            
            let now = Date()
            
            if granted {
                self.stateBox.value.consentLocked = true
                self.stateBox.value.consentBlocked = false
                self.stateBox.value.consentSignedAt = now
                self.container.consenter.armPush()
            } else {
                self.stateBox.value.consentLocked = false
                self.stateBox.value.consentBlocked = true
                self.stateBox.value.consentSignedAt = now
            }
            
            _ = priorLocked
            _ = priorBlocked
            
            let record = self.stateBox.value.toRecord()
            self.container.vault.stash(record)
            self.outcomeSubject.send(.enterCourt)
            callback()
        }
    }
    
    func deferConsent() {
        let now = Date()
        stateBox.value.consentSignedAt = now
        let record = stateBox.value.toRecord()
        container.vault.stash(record)
        outcomeSubject.send(.enterCourt)
    }
    
    func reportNetFell() -> Bool {
        guard !sequenceCompleted else {
            return false
        }
        sequenceCompleted = true
        return true
    }
}

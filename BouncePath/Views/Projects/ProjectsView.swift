import SwiftUI

// MARK: - Projects
struct ProjectsView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @EnvironmentObject var simulationStore: SimulationStore
    @State private var showCreate = false
    @State private var appeared = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient.bgGradient.ignoresSafeArea()
                GlowCircle(color: .ballTeal, size: 250, opacity: 0.12).offset(x: 100, y: -80)

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Projects").font(BPFont.display(28)).foregroundColor(.textPrimary)
                            Text("\(projectStore.projects.count) projects").font(BPFont.body(14)).foregroundColor(.textSecond)
                        }
                        Spacer()
                        Button(action: { showCreate = true }) {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white).padding(10)
                                .background(Circle().fill(LinearGradient.accentGradient))
                        }
                    }
                    .padding()

                    if projectStore.projects.isEmpty {
                        VStack(spacing: 16) {
                            Spacer()
                            Image(systemName: "folder.badge.plus")
                                .font(.system(size: 60))
                                .foregroundColor(.textMuted)
                            Text("No Projects Yet").font(BPFont.heading(20)).foregroundColor(.textPrimary)
                            Text("Create a project to organize your simulations").font(BPFont.body(14)).foregroundColor(.textMuted)
                            BPButton(title: "Create Project", icon: "plus") { showCreate = true }
                                .padding(.horizontal, 60)
                            Spacer()
                        }
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 12) {
                                ForEach(projectStore.projects) { project in
                                    NavigationLink(destination: ProjectDetailView(project: project)) {
                                        ProjectCard(project: project, simCount: simulationStore.simulationsForProject(project.id).count)
                                    }
                                    .padding(.horizontal)
                                    .opacity(appeared ? 1 : 0)
                                    .offset(y: appeared ? 0 : 20)
                                    .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.05), value: appeared)
                                }
                            }
                            .padding(.top, 8)
                            Spacer(minLength: 100)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) { appeared = true }
        }
        .sheet(isPresented: $showCreate) { CreateProjectView() }
    }
}

struct ProjectCard: View {
    let project: BPProject
    let simCount: Int

    var body: some View {
        BPCard {
            HStack(spacing: 14) {
                Circle()
                    .fill(project.color.opacity(0.2))
                    .frame(width: 50, height: 50)
                    .overlay(Image(systemName: "folder.fill").foregroundColor(project.color).font(.system(size: 22)))

                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name).font(BPFont.heading(16)).foregroundColor(.textPrimary)
                    Text(project.description).font(BPFont.body(13)).foregroundColor(.textSecond).lineLimit(1)
                    HStack(spacing: 6) {
                        BPBadge(text: "\(simCount) sims", color: project.color)
                        Text(project.createdAt, style: .date).font(BPFont.caption(11)).foregroundColor(.textMuted)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(.textMuted)
            }
        }
    }
}

// MARK: - Create Project
struct CreateProjectView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var selectedColor = "8B5CF6"

    let colorOptions = ["8B5CF6","22D3EE","2DD4BF","FACC15","F472B6","FB7185","22C55E","38BDF8","7C3AED","A78BFA"]

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text("New Project").font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    Color.clear.frame(width: 36)
                }
                .padding()

                VStack(spacing: 14) {
                    BPTextField(placeholder: "Project name", text: $name, icon: "folder")
                    BPTextField(placeholder: "Description", text: $description, icon: "text.alignleft")

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Color").font(BPFont.heading(14)).foregroundColor(.textPrimary)
                        HStack(spacing: 10) {
                            ForEach(colorOptions, id: \.self) { hex in
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 32, height: 32)
                                    .overlay(Circle().stroke(Color.white, lineWidth: selectedColor == hex ? 3 : 0))
                                    .scaleEffect(selectedColor == hex ? 1.2 : 1)
                                    .onTapGesture { withAnimation { selectedColor = hex } }
                            }
                        }
                    }
                }
                .padding(.horizontal)

                Spacer()

                BPButton(title: "Create Project", icon: "folder.badge.plus") {
                    guard !name.isEmpty else { return }
                    let p = BPProject(name: name, description: description, colorHex: selectedColor)
                    projectStore.addProject(p)
                    dismiss()
                }
                .disabled(name.isEmpty)
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
    }
}

// MARK: - Project Detail
struct ProjectDetailView: View {
    @State var project: BPProject
    @EnvironmentObject var simulationStore: SimulationStore
    @EnvironmentObject var projectStore: ProjectStore
    @State private var showEdit = false
    @State private var showCreateSim = false
    @State private var showDeleteAlert = false
    @Environment(\.dismiss) var dismiss

    var simulations: [Simulation] { simulationStore.simulationsForProject(project.id) }

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Hero
                    BPCard {
                        HStack(spacing: 14) {
                            Circle()
                                .fill(project.color.opacity(0.2))
                                .frame(width: 60, height: 60)
                                .overlay(Image(systemName: "folder.fill").foregroundColor(project.color).font(.system(size: 28)))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(project.name).font(BPFont.display(22)).foregroundColor(.textPrimary)
                                Text(project.description).font(BPFont.body(14)).foregroundColor(.textSecond)
                                Text(project.createdAt, style: .date).font(BPFont.caption(11)).foregroundColor(.textMuted)
                            }
                            Spacer()
                            Button(action: { showEdit = true }) {
                                Image(systemName: "pencil").font(.system(size: 14)).foregroundColor(.accentLight)
                                    .padding(8).background(Circle().fill(Color.bgMain))
                            }
                        }
                    }
                    .padding(.horizontal)

                    // Stats
                    HStack(spacing: 12) {
                        StatCard(value: "\(simulations.count)", label: "Simulations", icon: "waveform.path.ecg", color: project.color)
                    }
                    .padding(.horizontal)

                    // Simulations
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            SectionHeader(title: "Simulations")
                            Spacer()
                            Button(action: { showCreateSim = true }) {
                                Image(systemName: "plus.circle.fill").foregroundColor(.accentSoft)
                            }
                        }
                        .padding(.horizontal)

                        if simulations.isEmpty {
                            EmptyStateCard(message: "No simulations in this project", icon: "waveform.path.ecg")
                                .padding(.horizontal)
                        } else {
                            ForEach(simulations) { sim in
                                NavigationLink(destination: SimulationResultView(simulation: sim)) {
                                    SimulationRowCard(simulation: sim)
                                }
                                .padding(.horizontal)
                            }
                        }
                    }

                    Button(action: { showDeleteAlert = true }) {
                        HStack {
                            Image(systemName: "trash").font(.system(size: 14))
                            Text("Delete Project")
                        }
                        .font(BPFont.body(15))
                        .foregroundColor(.danger)
                        .padding()
                    }

                    Spacer(minLength: 100)
                }
                .padding(.top, 16)
            }
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete Project?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                projectStore.deleteProject(project)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete \"\(project.name)\" and all associated data.")
        }
        .sheet(isPresented: $showEdit) { EditProjectView(project: $project) }
        .sheet(isPresented: $showCreateSim) { CreateSimulationView() }
    }
}

struct EditProjectView: View {
    @Binding var project: BPProject
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var selectedColor = ""

    let colorOptions = ["8B5CF6","22D3EE","2DD4BF","FACC15","F472B6","FB7185","22C55E","38BDF8"]

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.textMuted).padding(10).background(Circle().fill(Color.cardDark))
                    }
                    Spacer()
                    Text("Edit Project").font(BPFont.heading(17)).foregroundColor(.textPrimary)
                    Spacer()
                    Color.clear.frame(width: 36)
                }
                .padding()

                VStack(spacing: 14) {
                    BPTextField(placeholder: "Project name", text: $name, icon: "folder")
                    BPTextField(placeholder: "Description", text: $description, icon: "text.alignleft")
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Color").font(BPFont.heading(14)).foregroundColor(.textPrimary)
                        HStack(spacing: 10) {
                            ForEach(colorOptions, id: \.self) { hex in
                                Circle().fill(Color(hex: hex)).frame(width: 32, height: 32)
                                    .overlay(Circle().stroke(Color.white, lineWidth: selectedColor == hex ? 3 : 0))
                                    .scaleEffect(selectedColor == hex ? 1.2 : 1)
                                    .onTapGesture { withAnimation { selectedColor = hex } }
                            }
                        }
                    }
                }
                .padding(.horizontal)

                Spacer()

                BPButton(title: "Save Changes", icon: "checkmark") {
                    project.name = name.isEmpty ? project.name : name
                    project.description = description.isEmpty ? project.description : description
                    if !selectedColor.isEmpty { project.colorHex = selectedColor }
                    projectStore.updateProject(project)
                    dismiss()
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
        .onAppear {
            name = project.name
            description = project.description
            selectedColor = project.colorHex
        }
    }
}

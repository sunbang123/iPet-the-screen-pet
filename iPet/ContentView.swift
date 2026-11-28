import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var pet: PetStore
    @EnvironmentObject private var pictureInPicture: PetPiPController
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            companionView
                .tabItem { Label("앵무새", systemImage: "bird.fill") }
                .tag(0)

            WritingRewardView()
                .tabItem { Label("메모", systemImage: "pencil.and.outline") }
                .tag(1)
        }
        .tint(.orange)
    }

    private var companionView: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Text(pet.moodText)
                            .font(.title2.bold())
                        Text("쓰다듬거나 잡아당겨 보세요")
                            .foregroundStyle(.secondary)
                    }

                    PetCharacterView()

                    speechScopePicker

                    statusGrid

                    HStack(spacing: 12) {
                        Button {
                            pet.feed()
                        } label: {
                            Label("밥 주기 · 10P", systemImage: "carrot.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                        .disabled(pet.writingPoints < 10)

                        Button {
                            pet.sleep()
                        } label: {
                            Label("재우기", systemImage: "moon.zzz.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("다른 앱 위에 띄우기")
                            .font(.headline)

                        PetPiPSourceView(
                            pictureInPicture: pictureInPicture,
                            expression: pet.reaction,
                            speechText: pet.speechText
                        )
                            .frame(maxWidth: .infinity)
                            .aspectRatio(16 / 9, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                        Text(pictureInPicture.statusMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)

                        Button {
                            pictureInPicture.isActive
                                ? pictureInPicture.stop()
                                : pictureInPicture.start()
                        } label: {
                            Label(
                                pictureInPicture.isActive ? "PiP 종료" : "PiP 펫 시작",
                                systemImage: pictureInPicture.isActive
                                    ? "pip.exit"
                                    : "pip.enter"
                            )
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!pictureInPicture.isReady)
                    }
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .padding()
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("iPet")
            .background(Color.orange.opacity(0.06))
        }
    }

    private var statusGrid: some View {
        Grid(horizontalSpacing: 24, verticalSpacing: 10) {
            GridRow {
                statusItem("친밀도", value: pet.affection, color: .pink)
                statusItem("배부름", value: pet.hunger, color: .orange)
                statusItem("에너지", value: pet.energy, color: .indigo)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var speechScopePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("앵무새가 읽을 기록", systemImage: "text.bubble.fill")
                .font(.headline)

            Picker(
                "낭독 범위",
                selection: Binding(
                    get: { pet.speechNoteScope },
                    set: { pet.setSpeechNoteScope($0) }
                )
            ) {
                ForEach(SpeechNoteScope.allCases) { scope in
                    Text(scope.title).tag(scope)
                }
            }
            .pickerStyle(.segmented)

            Text("선택한 기간의 저장된 메모를 앱과 PiP 말풍선에서 무작위로 읽어요.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func statusItem(_ title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 6) {
            Text("\(value)")
                .font(.title2.bold())
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

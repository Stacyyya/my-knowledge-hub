import SwiftUI

/// 마이크 버튼을 눌렀을 때 뜨는 음성 입력 시트.
/// 실시간 인식 결과와, 그 결과에서 뽑아낸 항목 미리보기를 보여준다.
struct VoiceInputView: View {
    @EnvironmentObject private var store: ShoppingStore
    @StateObject private var recognizer = SpeechRecognizer()
    @Environment(\.dismiss) private var dismiss

    private var parsedItems: [VoiceInputParser.ParsedItem] {
        VoiceInputParser.parse(recognizer.transcript)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text(recognizer.transcript.isEmpty
                     ? "예: \"우유하고 계란이랑 아기 기저귀 2팩\""
                     : recognizer.transcript)
                    .font(.title3)
                    .foregroundStyle(recognizer.transcript.isEmpty ? .secondary : .primary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 80)
                    .padding(.horizontal)

                if !parsedItems.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(parsedItems, id: \.name) { item in
                                Text(item.quantity.map { "\(item.name) \($0)" } ?? item.name)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(.tint.opacity(0.15), in: Capsule())
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                if let error = recognizer.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button {
                    if recognizer.isRecording {
                        recognizer.stopRecording()
                    } else {
                        Task { await recognizer.startRecording() }
                    }
                } label: {
                    Image(systemName: recognizer.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 32))
                        .frame(width: 80, height: 80)
                        .background(recognizer.isRecording ? .red : Color.accentColor, in: Circle())
                        .foregroundStyle(.white)
                }
                .accessibilityLabel(recognizer.isRecording ? "녹음 중지" : "녹음 시작")

                Text(recognizer.isRecording ? "듣고 있어요… 끝나면 버튼을 눌러 주세요." : "버튼을 누르고 말해 보세요.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical)
            .navigationTitle("말해서 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") {
                        recognizer.stopRecording()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("목록에 추가") {
                        recognizer.stopRecording()
                        store.add(parsed: parsedItems)
                        dismiss()
                    }
                    .disabled(parsedItems.isEmpty)
                }
            }
            .task {
                await recognizer.startRecording()
            }
            .onDisappear {
                recognizer.stopRecording()
            }
        }
    }
}

#Preview {
    VoiceInputView()
        .environmentObject(ShoppingStore())
}

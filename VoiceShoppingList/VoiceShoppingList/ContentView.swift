import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ShoppingStore
    @State private var showingVoiceInput = false
    @State private var newItemText = ""

    var body: some View {
        NavigationStack {
            List {
                recommendationSection
                shoppingListSection
            }
            .navigationTitle("장보기 목록")
            .toolbar {
                if store.checkedCount > 0 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            store.completePurchase()
                        } label: {
                            Label("구매 완료 (\(store.checkedCount))", systemImage: "cart.badge.checkmark")
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                micButton
            }
            .sheet(isPresented: $showingVoiceInput) {
                VoiceInputView()
                    .environmentObject(store)
                    .presentationDetents([.medium])
            }
        }
    }

    // MARK: - 추천 섹션

    @ViewBuilder
    private var recommendationSection: some View {
        let recs = store.recommendations
        Section {
            if recs.isEmpty {
                Text("체크한 항목을 \"구매 완료\"로 기록하면, 자주 사는 것과 주기적으로 사는 것을 여기서 미리 추천해 드려요.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(recs) { rec in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(rec.name)
                                if rec.isDue {
                                    Text("살 때 됐어요")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(.orange.opacity(0.2), in: Capsule())
                                        .foregroundStyle(.orange)
                                }
                            }
                            Text(rec.reason)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            store.add(name: rec.name)
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                        }
                        .buttonStyle(.borderless)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            store.removeFromHistory(rec.name)
                        } label: {
                            Label("이력 삭제", systemImage: "trash")
                        }
                    }
                }
            }
        } header: {
            Label("추천 목록", systemImage: "sparkles")
        }
    }

    // MARK: - 쇼핑 목록 섹션

    @ViewBuilder
    private var shoppingListSection: some View {
        Section {
            ForEach(store.items) { item in
                Button {
                    store.toggle(item)
                } label: {
                    HStack {
                        Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isChecked ? .green : .secondary)
                        Text(item.displayName)
                            .strikethrough(item.isChecked)
                            .foregroundStyle(item.isChecked ? .secondary : .primary)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
                .swipeActions {
                    Button(role: .destructive) {
                        store.remove(item)
                    } label: {
                        Label("삭제", systemImage: "trash")
                    }
                }
            }

            HStack {
                TextField("직접 입력해서 추가", text: $newItemText)
                    .onSubmit(addTypedItem)
                Button(action: addTypedItem) {
                    Image(systemName: "plus.circle")
                }
                .buttonStyle(.borderless)
                .disabled(newItemText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        } header: {
            Label("쇼핑 목록", systemImage: "checklist")
        } footer: {
            if store.items.isEmpty {
                Text("아래 마이크 버튼을 누르고 \"우유하고 계란이랑 기저귀\"처럼 말해 보세요.")
            }
        }
    }

    private var micButton: some View {
        Button {
            showingVoiceInput = true
        } label: {
            Label("말해서 추가하기", systemImage: "mic.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private func addTypedItem() {
        let parsed = VoiceInputParser.parse(newItemText)
        if parsed.isEmpty {
            store.add(name: newItemText)
        } else {
            store.add(parsed: parsed)
        }
        newItemText = ""
    }
}

#Preview {
    ContentView()
        .environmentObject(ShoppingStore())
}

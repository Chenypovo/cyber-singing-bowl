import SwiftUI

/// Interface text in the chosen language: Chinese, English, or whatever the system uses.
func tr(_ zh: String, _ en: String) -> String {
    let choice = store.string(forKey: "language")
    return choice == "zh" || (choice != "en" && Locale.preferredLanguages.first?.hasPrefix("zh") == true) ? zh : en
}

/// The window behind the Dock icon. It only writes preferences; Pet watches them and updates the bowl.
struct SettingsView: View {
    @ObservedObject var pet: Pet
    @AppStorage("skin") private var skin = "real"
    @AppStorage("tone") private var tone = "real"
    @AppStorage("volume") private var volume = 0.7
    @AppStorage("size") private var size = 180.0
    @AppStorage("onClose") private var onClose = "hide"
    @AppStorage("language") private var language = "system" // reading it here redraws the window when it changes

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 68, height: 68)
                VStack(alignment: .leading, spacing: 3) {
                    Text(tr("颂钵", "Singing Bowl")).font(.title2.weight(.semibold))
                    Text(tr("划过敲响，绕圈长鸣，按住拖动", "Pass over to strike, circle the rim to sing, hold to drag"))
                        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22).padding(.top, 6)

            Form {
                Section {
                    Toggle(tr("互动", "Interaction"), isOn: Binding(get: { !pet.stopped }, set: { pet.stopped = !$0 }))
                    Picker(tr("风格", "Style"), selection: $skin) { Text(tr("写实", "Realistic")).tag("real"); Text(tr("像素", "Pixel")).tag("pixel") }.pickerStyle(.segmented)
                    Picker(tr("音色", "Tone"), selection: $tone) { Text(tr("低沉", "Deep")).tag("real"); Text(tr("清亮", "Bright")).tag("pixel") }.pickerStyle(.segmented)
                    Slider(value: $volume, in: 0...1) { Text(tr("音量", "Volume")) }
                    Slider(value: $size, in: 100...360) { Text(tr("大小", "Size")) }
                } footer: {
                    if pet.stopped { Text(tr("已停止，仅可拖动", "Stopped. You can still drag the bowl.")) }
                }
                Section {
                    Picker(tr("关闭窗口时", "On close"), selection: $onClose) {
                        Text(tr("隐藏窗口", "Hide window")).tag("hide")
                        Text(tr("隐藏窗口和程序坞图标", "Hide window and Dock icon")).tag("hideDock")
                        Text(tr("退出", "Quit")).tag("quit")
                    }
                    Picker(tr("语言", "Language"), selection: $language) {
                        Text(tr("跟随系统", "System")).tag("system"); Text("中文").tag("zh"); Text("English").tag("en")
                    }
                }
            }
            .formStyle(.grouped).scrollDisabled(true).fixedSize(horizontal: false, vertical: true)

            HStack { Spacer(); Button(tr("退出颂钵", "Quit Singing Bowl")) { pet.quit() } }
                .padding(.horizontal, 22).padding(.bottom, 18)
        }
        .frame(width: 400)
    }
}

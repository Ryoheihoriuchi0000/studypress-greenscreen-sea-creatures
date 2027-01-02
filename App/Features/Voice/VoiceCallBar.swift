import SwiftUI
import UIKit

struct VoiceCallBar: View {
    @ObservedObject var voice: VoiceCallService
    let peerLabel: String

    var body: some View {
        switch voice.state {
        case .idle:
            EmptyView()

        case .requesting:
            banner(icon: "phone.arrow.up.right",
                   title: "声で話せるか聞いています…",
                   tint: Color.utaAccentSoft) {
                cancelButton("取り消す") { voice.hangUp() }
            }

        case .incoming:
            incoming

        case .connecting:
            banner(icon: "waveform",
                   title: "声を繋いでいます…",
                   tint: Color.utaAccentSoft) {
                cancelButton("やめる") { voice.hangUp() }
            }

        case .active:
            active

        case let .failed(message):
            banner(icon: "exclamationmark.triangle",
                   title: message,
                   tint: Color.utaRed) {
                HStack(spacing: 8) {
                    if message == VoiceCallService.micDeniedMessage {
                        settingsButton
                    }
                    cancelButton("閉じる") { voice.hangUp() }
                }
            }
        }
    }

    // MARK: - 着信

    private var incoming: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "phone.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.utaAccentSoft)
                VStack(alignment: .leading, spacing: 2) {
                    Text("声で話しませんか")
                        .font(.utaTitle(15))
                        .foregroundStyle(Color.utaTextPrimary)
                    Text("\(peerLabel) からの申請です")
                        .font(.utaCaption(11))
                        .foregroundStyle(Color.utaTextMuted)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Button {
                    voice.decline()
                } label: {
                    Text("いまはやめておく")
                        .font(.utaBody(14))
                        .foregroundStyle(Color.utaTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.utaSurface)
                        .clipShape(Capsule())
                }
                Button {
                    Task { await voice.accept() }
                } label: {
                    Text("声で話す")
                        .font(.utaTitle(14))
                        .foregroundStyle(Color.utaTextPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.utaAccent)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .background(Color.utaBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    // MARK: - 通話中

    private var active: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform")
                .font(.system(size: 15))
                .foregroundStyle(Color.utaAccentSoft)

            VStack(alignment: .leading, spacing: 2) {
                Text("声で話しています")
                    .font(.utaCaption(12))
                    .foregroundStyle(Color.utaTextPrimary)
                Text(voice.elapsedLabel)
                    .font(.utaBody(11).monospacedDigit())
                    .foregroundStyle(Color.utaTextMuted)
            }

            Spacer()

            iconButton(voice.isMuted ? "mic.slash.fill" : "mic.fill",
                       on: voice.isMuted) { voice.toggleMute() }
            iconButton(voice.isSpeakerOn ? "speaker.wave.2.fill" : "speaker.fill",
                       on: voice.isSpeakerOn) { voice.toggleSpeaker() }

            Button {
                voice.hangUp()
            } label: {
                Image(systemName: "phone.down.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.utaTextPrimary)
                    .frame(width: 34, height: 34)
                    .background(Color.utaRed)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.utaBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    // MARK: - 部品

    private func banner(icon: String, title: String, tint: Color,
                        @ViewBuilder trailing: () -> some View) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(tint)
            Text(title)
                .font(.utaCaption(12))
                .foregroundStyle(Color.utaTextPrimary)
            Spacer()
            trailing()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.utaBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private var settingsButton: some View {
        Button {
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        } label: {
            Text("アプリの設定へ")
                .font(.utaCaption(12))
                .foregroundStyle(Color.utaTextPrimary)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Color.utaAccent)
                .clipShape(Capsule())
        }
    }

    private func cancelButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.utaCaption(12))
                .foregroundStyle(Color.utaTextSecondary)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Color.utaSurface)
                .clipShape(Capsule())
        }
    }

    private func iconButton(_ name: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 13))
                .foregroundStyle(on ? Color.utaBgDeep : Color.utaTextPrimary)
                .frame(width: 34, height: 34)
                .background(on ? Color.utaAccentSoft : Color.utaSurface)
                .clipShape(Circle())
        }
    }
}

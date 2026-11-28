# iPet for iPad

개인용 iPad 화면 펫 프로토타입입니다. 메인 앱에서는 펫과 교감하고 Apple Pencil로 메모해 간식 포인트를 얻습니다. 다른 앱을 사용할 때는 Picture in Picture(PiP) 창에 펫 애니메이션을 표시합니다.

## 목표 기기

- iPad mini 7 (A17 Pro)
- 확인 대상 OS: iPadOS 27.2.1
- 최소 배포 대상: iPadOS 17.0

최소 배포 대상을 낮게 둬도 iPadOS 27에서 실행할 수 있습니다. 사용 중인 기능은 최신 전용 API를 요구하지 않습니다.

## 현재 MVP

- SwiftUI 펫 화면
- 쓰다듬기와 드래그 교감
- 배고픔, 친밀도, 에너지 로컬 저장
- PencilKit 메모 및 필기 보상
- `AVSampleBufferDisplayLayer` 기반 PiP 펫 실험
- GitHub Actions unsigned IPA 빌드

PiP는 iPadOS가 관리하는 동영상 창이므로 그 안에서 펫을 직접 만지거나 Apple Pencil로 입력할 수 없습니다. PiP 창의 이동은 시스템 제스처를 사용하고, 교감은 메인 앱으로 돌아와서 진행합니다.

## GitHub Actions 빌드

1. 이 저장소를 GitHub의 `main` 브랜치에 푸시합니다.
2. Actions 탭에서 **Build unsigned iPad IPA**를 실행합니다.
3. 완료된 실행의 Artifacts에서 `iPet-unsigned-ipa`를 받습니다.
4. Windows의 **Sideloadly** 또는 **AltServer 직접 사이드로드** 기능으로 IPA를 다시 서명해 설치합니다.
5. iPad에서 개발자 모드를 켜고 해당 Apple ID 프로파일을 신뢰합니다.

무료 Apple ID로 설치한 앱은 일반적으로 7일마다 갱신해야 합니다.

> 이 Artifact는 의도적으로 서명되지 않았기 때문에 `embedded.mobileprovision`이 없습니다. Diawi, InstallOnAir 같은 OTA 배포 서비스에는 업로드할 수 없습니다. 그런 서비스는 미리 서명되고 대상 iPad의 UDID가 포함된 provisioning profile이 들어 있는 IPA를 요구합니다.

### Windows에서 AltServer로 직접 설치

1. iPad를 USB로 연결하고 컴퓨터를 신뢰합니다.
2. Windows 알림 영역의 AltServer 아이콘을 **Shift를 누른 채 클릭**합니다.
3. **Sideload .ipa…**를 선택하고 `iPet-unsigned.ipa`를 지정합니다.
4. Apple ID 인증을 완료하면 AltServer가 provisioning profile을 발급받아 IPA를 재서명하고 설치합니다.

Sideloadly를 사용할 때는 IPA를 창에 끌어놓고 Apple ID와 연결된 iPad를 선택한 뒤 **Start**를 누릅니다.

## 로컬 프로젝트 생성

macOS에서 XcodeGen이 설치되어 있다면 다음 명령으로 프로젝트를 만들 수 있습니다.

```sh
xcodegen generate
open iPet.xcodeproj
```

# iPet for iPad

개인용 iPad 화면 펫 프로토타입입니다. 메인 앱에서는 펫과 교감하고 Apple Pencil로 메모해 간식 포인트를 얻습니다. 다른 앱을 사용할 때는 Picture in Picture(PiP) 창에 펫 애니메이션을 표시합니다.

<img width="1133" height="744" alt="IMG_0436" src="https://github.com/user-attachments/assets/44c46da4-4d4e-4b01-891d-fd4334e77169" />
<hr>
<img width="1133" alt="IMG_0438" src="https://github.com/user-attachments/assets/1f7421e7-0013-416f-aaef-e472cdabc210" />
<img width="1133" alt="IMG_0437" src="https://github.com/user-attachments/assets/5827299c-7c42-499e-8c61-30125b711e3d" />

## 목표 기기

- iPad mini 7 (A17 Pro)
- 확인 대상 OS: iPadOS 27.2.1
- 최소 배포 대상: iPadOS 17.0

최소 배포 대상을 낮게 둬도 iPadOS 27에서 실행할 수 있습니다. 사용 중인 기능은 최신 전용 API를 요구하지 않습니다.

## 현재 MVP

- SwiftUI 펫 화면
- 쓰다듬기와 드래그 교감
- 배고픔, 친밀도, 에너지 로컬 저장
- PencilKit 메모, Vision 글씨 인식 및 필기 보상
- 저장한 메모별 삭제 기능
- 오늘 저장한 필기를 무작위로 따라 말하는 픽셀 앵무새 말풍선
- 말풍선 낭독 범위를 오늘, 최근 7일, 전체 기록 중에서 선택하고 기기에 저장
- PiP 창에서 앵무새 위에 오늘의 메모 및 반응 말풍선 표시
- 쓰다듬기, 먹이, 날갯짓, 수면에 따른 표정과 반응 대사
- 픽셀 구름이 있는 하늘색 메인 화면 및 PiP 배경
- `AVPictureInPictureVideoCallViewController`와 `AVSampleBufferDisplayLayer` 기반 PiP 펫 실험
- GitHub Actions unsigned IPA 빌드

PiP는 iPadOS가 관리하는 동영상 창이므로 그 안에서 펫을 직접 만지거나 Apple Pencil로 입력할 수 없습니다. PiP 창의 이동은 시스템 제스처를 사용하고, 교감은 메인 앱으로 돌아와서 진행합니다.

## GitHub Actions 빌드

1. 이 저장소를 GitHub의 `main` 브랜치에 푸시합니다.
2. Actions 탭에서 **Build unsigned iPad IPA**를 실행합니다.
3. 완료된 실행의 Artifacts에서 `iPet-unsigned-ipa`를 받습니다.
4. ZIP을 푼 뒤 Windows의 **Sideloadly**로 `iPet-unsigned.ipa`를 다시 서명해 설치합니다.
5. iPad에서 개발자 모드를 켜고 해당 Apple ID 프로파일을 신뢰합니다.

무료 Apple ID로 설치한 앱은 일반적으로 7일마다 갱신해야 합니다.

> 이 Artifact는 의도적으로 서명되지 않았기 때문에 `embedded.mobileprovision`이 없습니다. Diawi, InstallOnAir 같은 OTA 배포 서비스에는 업로드할 수 없습니다. Sideloadly가 설치 과정에서 provisioning profile을 발급받고 앱을 다시 서명합니다.

### Windows에서 Sideloadly로 설치

1. Sideloadly와 Apple 웹사이트판 iTunes 및 iCloud를 설치하고 Windows를 재시작합니다.
2. 잠금 해제한 iPad를 데이터 전송이 가능한 USB 케이블로 연결합니다.
3. iPad의 **이 컴퓨터를 신뢰** 창에서 **신뢰**를 누릅니다.
4. Sideloadly를 열고 `iPet-unsigned.ipa`를 창에 끌어놓습니다.
5. **iDevice**에서 연결된 iPad를 선택합니다.
6. **Apple account**에 사이드로딩에 사용할 Apple ID 이메일을 입력합니다.
7. 설치 방식은 **Apple ID Sideload**로 두고, 가능하면 자동 갱신을 활성화합니다.
8. **Start**를 누른 뒤 Apple ID 암호와 2단계 인증을 완료합니다.

설치 후 iPad에서 다음 설정을 완료합니다.

1. **설정 → 개인정보 보호 및 보안 → 개발자 모드**를 켜고 재시동합니다.
2. **설정 → 일반 → VPN 및 기기 관리**에서 사용한 Apple ID의 개발자 앱을 신뢰합니다.
3. iPet을 실행하고 미리보기 아래의 **PiP 펫 시작**을 누릅니다.

Sideloadly의 **iDevice** 목록에 iPad가 없다면 먼저 iTunes가 iPad를 인식하는지 확인합니다. 사진 접근 창만 표시되고 iTunes에는 보이지 않는 경우 Apple Mobile Device 드라이버가 설치되지 않은 상태일 수 있으므로 Apple 웹사이트판 iTunes와 iCloud를 다시 설치합니다.

앱을 업데이트하거나 7일 서명을 갱신할 때는 동일한 Apple ID와 Bundle ID로 새 IPA를 다시 설치하면 기존 앱을 덮어쓸 수 있습니다.

## 로컬 프로젝트 생성

macOS에서 XcodeGen이 설치되어 있다면 다음 명령으로 프로젝트를 만들 수 있습니다.

```sh
xcodegen generate
open iPet.xcodeproj
```

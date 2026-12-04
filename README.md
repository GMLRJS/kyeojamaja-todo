<h1 align="center">켜자마자</h1>

<p align="center">
  인스타를 켜는 순간 “아 그거 해야지”를 알려 주는 투두 앱
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-black?logo=apple">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white">
  <img src="https://img.shields.io/badge/App%20Intents-단축어-555">
</p>

---

## 하는 일

할 일을 적고 앱을 하나 묶어 두면, 그 앱을 켤 때 아직 안 끝난 할 일을 알림으로 보내 줍니다.

- 예: "엄마한테 사진 보내기" + 카카오톡 → 카톡을 켜는 순간 알림
- 같은 앱은 30분에 한 번만 알려서 귀찮지 않게
- 적고, 체크하고, 끝낸 일은 따로 모아 보기

## 만든 방법

아이폰은 다른 앱이 켜지는 걸 앱이 직접 알 수 없습니다. 그래서 **단축어 자동화**를 다리로 썼습니다.

```
[인스타 실행] → 단축어 자동화 "앱이 열릴 때"
             → 켜자마자의 App Intent "할 일 확인(앱: 인스타)"
             → 안 끝난 할 일이 있으면 알림
```

- `Intents.swift`: 단축어에서 고를 수 있는 "연결한 앱"(`AppEntity`)과 "할 일 확인" 동작(`AppIntent`)
- `AppsView.swift`: 앱마다 자동화를 한 번만 만들면 되도록 단계별 안내
- `Notifier.swift`: 앱별 30분 간격 제한과 알림

## 겪은 문제와 해결

### 1. 아이폰 앱은 다른 앱이 켜지는 걸 알 수 없습니다
- **문제**: iOS는 앱끼리 엄격하게 막혀 있어서 “지금 인스타가 켜졌다”를 내 앱이 직접 감지할 방법이 없습니다.
- **해결**: 아이폰 기본 **단축어 자동화(“앱이 열릴 때”)**를 다리로 썼습니다. 내 앱은 `AppIntent`로 “할 일 확인” 동작을 내놓고, 단축어에서 고를 수 있게 연결한 앱 목록을 `AppEntity`로 노출합니다. 자동화는 사용자가 앱마다 한 번 만들어야 해서, `AppsView`에 단계별 안내를 넣었습니다.

### 2. 앱을 켤 때마다 알림이 오면 금방 꺼 버립니다
- **문제**: 인스타는 하루에도 수십 번 켜는데, 매번 알림이 오면 알림 자체를 꺼 버리게 됩니다.
- **해결**: 같은 앱은 **30분에 한 번만** 알리게 했습니다 (`Notifier.cooldown = 30 * 60`). 안 끝난 할 일이 없으면 알림을 보내지 않습니다.

### 3. 빌드는 되는데 폰에 설치가 안 됐습니다
- **문제**: 빌드는 성공했는데 실기기 설치가 거절됐습니다.
- **원인**: 무료 Apple 개발자 계정은 직접 설치한 앱을 **3개까지만** 둘 수 있는데, 이미 다른 앱 3개(그거망고, 개미집, 눈을감자)가 설치돼 있었습니다.
- **해결**: 유료 개발자 프로그램에 가입해서 제한을 풀었습니다. 승인 뒤 `project.yml`의 팀 ID만 바꾸면 됩니다.

## 구조

```
KyeonjaTodo/
├── KyeonjaTodo/
│   ├── ContentView.swift  # 할 일 목록
│   ├── AppsView.swift     # 연결한 앱과 단축어 안내
│   ├── Intents.swift      # 단축어용 App Intent
│   ├── Notifier.swift     # 알림
│   ├── TodoStore.swift    # 저장
│   └── Models.swift
└── project.yml            # XcodeGen 설정
```

## 빌드

```bash
brew install xcodegen
xcodegen generate
open KyeonjaTodo.xcodeproj
```

## 다음에 할 것

- 잠금화면 카드(Live Activity)
- 홈 화면 위젯

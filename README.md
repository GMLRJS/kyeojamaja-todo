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

## 무엇을 하나요

할 일을 적고 앱을 하나 묶어 두면, 그 앱을 켤 때 아직 안 끝난 할 일을 알림으로 보내 줘요.

- 예: "엄마한테 사진 보내기" + 카카오톡 → 카톡을 켜는 순간 알림
- 같은 앱은 30분에 한 번만 알려서 귀찮지 않게
- 적고, 체크하고, 끝낸 일은 따로 모아 보기

## 어떻게 만들었나요

아이폰은 다른 앱이 켜지는 걸 앱이 직접 알 수 없어요. 그래서 **단축어 자동화**를 다리로 썼어요.

```
[인스타 실행] → 단축어 자동화 "앱이 열릴 때"
             → 켜자마자의 App Intent "할 일 확인(앱: 인스타)"
             → 안 끝난 할 일이 있으면 알림
```

- `Intents.swift`: 단축어에서 고를 수 있는 "연결한 앱"(`AppEntity`)과 "할 일 확인" 동작(`AppIntent`)
- `AppsView.swift`: 앱마다 자동화를 한 번만 만들면 되도록 단계별 안내
- `Notifier.swift`: 앱별 30분 간격 제한과 알림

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

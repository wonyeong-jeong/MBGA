# MBGA
Make Body Great Again — 운동 기록 웹앱

## 설정 가이드

아이폰·안드로이드·PC 브라우저에서 접속하는 운동 기록 사이트입니다.
이메일과 비밀번호로 회원가입하고, 기록은 사람마다 따로 저장됩니다.
홈 화면에 추가하면 앱처럼 전체 화면으로 열립니다.

필요한 것은 모두 무료입니다. AI 기능만 사용량에 따라 비용이 생깁니다.

| 서비스 | 용도 | 비용 |
|---|---|---|
| Supabase | 로그인, 회원 정보, 기록 저장 | 무료 등급 |
| GitHub Pages | 사이트 호스팅 | 무료 |
| Anthropic API (선택) | 인바디 사진 읽기, 식단 추정 | 사용량만큼 (건당 몇 원 수준) |

---

## 1. Supabase 프로젝트 만들기 (10분)

1. https://supabase.com 에 가입한 뒤 **New project**를 누릅니다. Region은 **Northeast Asia (Seoul)**로 고르고, DB 비밀번호는 아무거나 정해 두세요.
2. 왼쪽 메뉴 **SQL Editor → New query**에 `supabase/schema.sql` 전체를 붙여넣고 **Run**을 누릅니다. "Success"가 나오면 됩니다.
3. **Authentication → Sign In / Providers → Email**에서 **Confirm email을 끕니다**.
   - 기본 메일 서버는 프로젝트 팀원에게만 메일을 보냅니다. 그래서 켜 두면 다른 사람은 확인 메일을 받지 못해 가입을 마칠 수 없습니다.
   - 나중에 메일 서비스(Resend, Brevo 등 무료 SMTP)를 연결하면 다시 켜도 됩니다. **비밀번호 찾기 메일도 SMTP를 연결해야 다른 사람에게 갑니다.**

## 2. 키를 config.js에 넣기

**Project Settings → API Keys**(또는 상단의 **Connect** 버튼)에서 아래 두 값을 복사해 `config.js`에 넣습니다.

```js
window.GYM_CONFIG = {
  supabaseUrl: 'https://xxxx.supabase.co',
  supabaseKey: 'sb_publishable_...'   // Publishable key 또는 anon public key
};
```

> Publishable(anon) 키는 공개돼도 괜찮습니다. 각 사용자는 RLS 규칙 때문에 자기 기록만 볼 수 있습니다.
> **secret / service_role 키는 절대 넣지 마세요.**

## 3. GitHub Pages에 올리기 (5분)

1. https://github.com 에 가입한 뒤 **New repository**를 누릅니다. 이름은 예를 들어 `gymlog`로 하고 **Public**으로 만듭니다.
2. 저장소 화면에서 **Add file → Upload files**를 누르고, 이 폴더의 파일을 **supabase 폴더만 빼고** 전부 끌어다 놓은 뒤 **Commit**을 누릅니다.
   - 올릴 파일: `index.html`, `config.js`, `manifest.webmanifest`, `sw.js`, `icon-192.png`, `icon-512.png`, `apple-touch-icon.png`
3. **Settings → Pages → Branch: main / (root) → Save**를 누릅니다.
4. 1~2분 뒤 `https://아이디.github.io/gymlog/`로 접속됩니다.

## 4. Supabase에 사이트 주소 등록

**Authentication → URL Configuration**에서 다음을 입력합니다.
- **Site URL**: `https://아이디.github.io/gymlog/`
- **Redirect URLs**: 같은 주소를 추가

이제 회원가입과 로그인이 됩니다. AI 없이도 모든 기록 기능을 쓸 수 있습니다.

## 5. (선택) AI 기능 켜기 — 인바디 사진 읽기, 식단 추정

1. https://console.anthropic.com 에서 결제 수단을 등록하고 **API Key**를 만듭니다. 사용량 한도(Limits)도 낮게 걸어 두면 안심입니다.
2. Supabase **Edge Functions → Secrets**에 `ANTHROPIC_API_KEY` = 발급받은 키를 추가합니다.
3. **Edge Functions → Deploy a new function → Via Editor**를 누르고 이름을 **`ai`**로 정합니다. `supabase/functions/ai/index.ts` 내용을 붙여넣고 **Deploy**를 누릅니다.
   - "Verify JWT"는 켜 둔 상태로 둡니다. 로그인한 사람만 호출할 수 있게 됩니다.
4. (선택) Secrets에 `AI_DAILY_LIMIT`(1인당 하루 횟수, 기본 30)과 `AI_MODEL`(기본 `claude-haiku-5-5`)을 넣어 조정할 수 있습니다.

## 6. 홈 화면에 앱으로 추가

- **아이폰**: Safari로 사이트 열기 → 공유 버튼 → **홈 화면에 추가**
- **안드로이드**: 크롬으로 사이트 열기 → ⋮ 메뉴 → **홈 화면에 추가** 또는 **앱 설치**

## 7. 기존 Claude 사이트 기록 옮기기

1. 기존(claude.ai) 사이트의 **설정 → 전체 데이터 JSON 복사**를 누릅니다.
2. 새 사이트에 로그인해 **설정 → 백업·가져오기**에 붙여넣고 **가져오기**를 누릅니다.

---

### 수정할 때

`index.html`만 고쳐서 GitHub에 다시 올리면 바로 반영됩니다. 사용자 기록은 그대로 유지됩니다.
홈 화면 앱이 예전 화면을 보여주면 앱을 한 번 완전히 닫았다가 다시 여세요.

### 저장 구조

- `profiles`: 이메일, 이름, 닉네임(중복 불가), 나이, 성별, 키
- `entries`: 운동·체크인·신체·식단·설정 기록 (본인 행만 읽기/쓰기)
- 비밀번호는 Supabase Auth가 암호화해서 보관합니다. 이 앱의 DB에는 저장되지 않습니다.
- 회원 탈퇴를 누르면 계정과 모든 기록이 즉시 삭제됩니다.

### 오프라인

헬스장처럼 신호가 약한 곳에서 기록하면 폰에 먼저 저장됩니다. 연결되면 자동으로 서버에 올라갑니다.
설정 탭 위쪽에 '저장 대기 중'이 보이면 아직 올라가지 않은 기록이 있다는 뜻입니다.

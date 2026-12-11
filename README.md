# Self Study

백엔드 개발자 취업 준비 · **하루에 최소 하나 이상 문제 풀기**

## 스터디 로그

| No  | 날짜       | 분야 | 주제                               | 상태       |
|-----|------------|------|------------------------------------|------------|
| 001 | 2026-12-11 | SQL  | [스칼라 서브쿼리 & 인라인 뷰][001] | 🟡 실습 중 |

[001]: <sql/001_스칼라-인라인뷰_261211/lesson.md>

- 주제를 누르면 lesson.md가 열립니다. 같은 폴더에 practice.sql, interview.md가 있어요.
- 상태: 🟡 실습 중 → 🟢 채점 완료 → 🔁 복습 필요

## 폴더 이름 규칙

```text
{세 자리 번호}_{공부한 주제}_{날짜 YYMMDD}
예) 001_스칼라-인라인뷰_261211
```

- **번호**: 분야와 상관없이 공부한 순서대로 001, 002, 003 … (위 스터디 로그의 No와 같음)
- **주제**: 여러 단어는 `-`로 연결합니다 (`_`는 번호·주제·날짜를 구분하는 데만 씀)
- **날짜**: 공부한 날의 연·월·일 6자리 (2026-12-11 → `261211`)
- 폴더는 분야 폴더(`sql/` 등) 안에 만듭니다

## 폴더 구조

```text
self_study/
├─ README.md                 스터디 로그 (지금 이 파일)
├─ commit_rule.txt           커밋 메시지 규칙
├─ db/
│  └─ setup.sql              실습용 study DB 만들기 (테이블 + 데이터)
└─ sql/                      SQL 학습
   └─ 001_스칼라-인라인뷰_261211/
      ├─ lesson.md           개념 정리
      ├─ practice.sql        실습 문제 (여기에 직접 풀기)
      └─ interview.md        면접 질문
```

## 실습 DB (로컬 MySQL 8.0)

PC에 설치된 MySQL 서버(서비스 `MySQL80`, Windows 시작 시 자동 실행)에 **`study` 데이터베이스**를 따로 만들어 씁니다.

| 항목            | 값                                           |
|-----------------|----------------------------------------------|
| Host / Port     | `127.0.0.1` / `3306` (기존 연결 그대로 사용) |
| User / Password | `root` / 본인 비밀번호 (파일에는 적지 않음)  |
| Database        | `study`                                      |

### 처음 한 번: study DB 만들기

**방법 A. Workbench**

1. 기존 3306 연결로 접속
2. `File → Open SQL Script...` → `db/setup.sql` 열기
3. `Ctrl + Shift + Enter` (파일 전체 실행)
4. 왼쪽 `SCHEMAS` 패널 새로고침(🔄) → `study`가 보이면 성공

**방법 B. 터미널** (`Enter password:`가 나오면 비밀번호 입력, 입력해도 화면에는 안 보임)

```powershell
& "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -uroot -p --default-character-set=utf8mb4 -e "source C:/self_study/db/setup.sql"
```

> `ERROR 1007 ... database exists` 가 나오면 이미 `study` DB가 있다는 뜻입니다. 기존 데이터를 지키려고 거기서 멈추게 만들었어요.

### 공부할 때

- **Workbench**: 왼쪽 `SCHEMAS`에서 `study`를 더블클릭(굵게 표시) → 쿼리 실행 시 `study`가 기본 DB가 됩니다
- **VS Code Database Client**: 기존 3306 연결을 새로고침하면 `study`가 보입니다

### 처음 상태로 되돌리기

실습하다 데이터를 망가뜨렸다면 아래를 실행한 뒤 `setup.sql`을 다시 실행합니다. **`study` DB만** 지워집니다.

```sql
DROP DATABASE study;
```

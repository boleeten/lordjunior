-- 2026-12-17 유년부 학생 상: 학생마다 상 하나를 지정하는 칸을 더한다 (junior 스키마만. 초등부 public 은 건드리지 않는다)
-- 상 이름 목록은 앱의 src/config/awards.ts 에 있고, DB 에는 상의 id(예: mvp)만 저장한다.
-- Supabase 대시보드 → SQL Editor 에 전체를 붙여 넣고 Run. 여러 번 실행해도 안전하다.

alter table junior.students add column if not exists award text check (award is null or char_length(award) <= 40);

-- 확인용: award 한 줄이 나오면 완료
select column_name, data_type from information_schema.columns
where table_schema = 'junior' and table_name = 'students' and column_name = 'award';

-- 2026-12-24 유년부 학생 상태에 '진급예정'을 더한다: 다음 학년도 1학년을 미리 등록 (junior 스키마만. 초등부 public 은 건드리지 않는다)
-- Supabase 대시보드 → SQL Editor 에 전체를 붙여 넣고 Run. 기존 학생 정보는 바뀌지 않고, 여러 번 실행해도 안전하다.

alter table junior.students drop constraint if exists students_status_check;
alter table junior.students add constraint students_status_check check (status in ('등록', '새친구', '장결자', '교회이동', '졸업', '진급예정'));

-- 확인용: 한 줄이 나오고 그 안에 진급예정이 보이면 완료
select conname, pg_get_constraintdef(oid) from pg_constraint
where conrelid = 'junior.students'::regclass and conname = 'students_status_check';

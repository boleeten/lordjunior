-- 2026-12-26 유년부 학생 상: 한 학생이 상을 여러 개 받을 수 있게 저장 길이를 늘린다 (junior 스키마만. 초등부 public 은 건드리지 않는다)
-- 상 id 를 쉼표로 이어 저장한다 (예: joseph,david). 이미 지정한 상은 그대로 남는다.
-- Supabase 대시보드 → SQL Editor 에 전체를 붙여 넣고 Run. 여러 번 실행해도 안전하다.

alter table junior.students drop constraint if exists students_award_check;
alter table junior.students add constraint students_award_check check (award is null or char_length(award) <= 200);

-- 확인용: 200 이 들어 있는 한 줄이 나오면 완료
select conname, pg_get_constraintdef(oid) as rule from pg_constraint
where conrelid = 'junior.students'::regclass and conname = 'students_award_check';

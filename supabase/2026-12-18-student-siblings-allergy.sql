-- 2026-12-18 유년부 학생 정보: 형제자매·알레르기 칸을 더한다 (junior 스키마만. 초등부 public 은 건드리지 않는다)
-- Supabase 대시보드 → SQL Editor 에 전체를 붙여 넣고 Run. 여러 번 실행해도 안전하다.

alter table junior.students add column if not exists siblings text not null default '' check (char_length(siblings) <= 200);
alter table junior.students add column if not exists allergy text not null default '' check (char_length(allergy) <= 200);

-- 확인용: allergy, siblings 두 줄이 나오면 완료
select column_name, data_type from information_schema.columns
where table_schema = 'junior' and table_name = 'students' and column_name in ('siblings', 'allergy') order by 1;

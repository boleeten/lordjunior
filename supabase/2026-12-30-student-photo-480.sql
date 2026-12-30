-- 학생 사진 해상도 480×480: 한 장 크기 제한을 늘린다. Supabase church-attendance 프로젝트, junior 스키마(유년부)만 바꾼다. 여러 번 실행해도 된다.
begin;

alter table junior.students drop constraint if exists students_photo_size;
alter table junior.students add constraint students_photo_size check (photo is null or (photo like 'data:image/%' and length(photo) <= 100000));

commit;

select count(*) as "크기 제한 (1이면 정상)" from pg_constraint
where conrelid = 'junior.students'::regclass and conname = 'students_photo_size' and pg_get_constraintdef(oid) like '%100000%';

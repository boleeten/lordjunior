-- 주님의교회 유년부 출석관리 — 전체 설정 (이 파일 하나만 실행)
-- ⚠️⚠️ 이 파일은 church-attendance Supabase 프로젝트의 `junior` 스키마 전용이다.
--     같은 프로젝트의 `public` 스키마는 초등부가 운영 중이다. 이 파일은 public 을 전혀 건드리지 않는다.
--     다른 스키마용으로 고쳐 쓰거나, 아래 'set local search_path' 줄을 지우고 실행하지 말 것.
-- 사용법: Supabase 대시보드 → SQL Editor 에 전체를 붙여넣고 Run. 여러 번 실행해도 된다.
-- 실행 뒤 Settings → Data API → Exposed schemas 에 junior 를 더해야 앱이 표를 읽을 수 있다 (public 은 그대로 둔다).
-- 맨 아래에서 처음 쓸 반(1부 학년별 4개, 2부 학년별 3개, 새친구반 부마다 1개)도 함께 만든다.

begin;
create schema if not exists junior;
-- 이 실행 안에서 이름 앞에 스키마가 없는 표·함수는 모두 junior 의 것으로 찾는다
-- (특히 권한 정책 안의 is_admin() 등이 초등부의 public 함수를 가리키지 않게 한다)
set local search_path = junior, extensions;

-- ───────── 테이블 ─────────
create table if not exists junior.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  login_id text not null unique,            -- 로그인 아이디. Auth 이메일은 `${login_id}@junior.attendance.local`
  name text not null,
  roles text[] not null default '{teacher}', -- teacher | head | admin | super | owner
  "group" int check ("group" in (1, 2)),
  title text,
  active boolean not null default true,
  must_change_password boolean not null default true,
  push_allowed boolean not null default false,
  admin_scope text,
  birth_date text check (birth_date is null or birth_date ~ '^\d{4}-\d{2}-\d{2}$'), -- 교사 생년월일. 음력 2월 30일도 있어 글자로 저장
  birth_lunar boolean not null default false -- true면 음력
);

create table if not exists junior.classes (
  id text primary key,                       -- 예: g1-1-1, 새친구반은 g1-new
  "group" int not null check ("group" in (1, 2)),
  grade int not null check (grade = 0 or grade between 1 and 3), -- 0 = 새친구반
  no int not null,
  capacity int not null default 10,
  unique ("group", grade, no)
);

create table if not exists junior.teacher_assignments (
  user_id uuid not null references junior.profiles (id) on delete cascade,
  class_id text not null references junior.classes (id) on delete cascade,
  kind text not null check (kind in ('담임', '보조')),
  primary key (user_id, class_id, kind)
);

create table if not exists junior.students (
  id text primary key,
  name text not null,
  gender text check (gender in ('남', '여')),
  birth_date date, -- 생년월일. 관리자와 그 반 교사가 입력·수정
  class_id text references junior.classes (id), -- 비어 있으면 반 미배정
  status text not null default '등록' check (status in ('등록', '새친구', '장결자', '교회이동', '졸업', '진급예정')),
  phone text not null default '',
  guardian_phone text not null default '',
  guardian_rel text not null default '모',
  siblings text not null default '' check (char_length(siblings) <= 200), -- 형제자매 학생 이름(직접 적음)
  allergy text not null default '' check (char_length(allergy) <= 200),
  award text check (award is null or char_length(award) <= 200), -- 상 id, 여러 개면 쉼표로 이음 (이름은 앱의 src/config/awards.ts)
  photo text  -- 잘라서 줄인 480×480 이미지(data URL). 원본은 저장하지 않는다
);
-- 사진 용량 제한(약 70KB 이하): 무료 한도(DB 500MB) 안에서 관리하기 위한 장치
alter table junior.students drop constraint if exists students_photo_size;
alter table junior.students add constraint students_photo_size check (photo is null or (photo like 'data:image/%' and length(photo) <= 100000));

-- 같은 주일·같은 학생의 출석은 한 줄만 존재한다(중복 방지). 줄이 없으면 미확인.
create table if not exists junior.student_marks (
  date date not null,
  student_id text not null references junior.students (id) on delete cascade,
  mark text not null check (mark in ('P', 'A')),
  primary key (date, student_id)
);

create table if not exists junior.teacher_marks (
  date date not null,
  teacher_id uuid not null references junior.profiles (id) on delete cascade,
  mark text not null check (mark in ('P', 'A')),
  primary key (date, teacher_id)
);

-- 출석부 완료 상태. target 은 `class:<반 id>` 또는 `group:<1|2>`
create table if not exists junior.sessions (
  date date not null,
  target text not null,
  completed boolean not null default false,
  saved_at timestamptz not null default now(),
  saved_by uuid references junior.profiles (id),
  primary key (date, target)
);

create table if not exists junior.visit_notes (
  id text primary key,
  student_id text not null references junior.students (id) on delete cascade,
  date date not null,
  reason text,
  content text not null default '',
  author_id uuid not null references junior.profiles (id),
  created_at timestamptz not null default now()
);
-- 최고 관리자의 심방 답변 (이미 만든 DB에도 다시 실행하면 열이 추가된다)
alter table junior.visit_notes add column if not exists reply text;
alter table junior.visit_notes add column if not exists reply_by uuid references junior.profiles (id);
alter table junior.visit_notes add column if not exists reply_at timestamptz;

create table if not exists junior.notifications (
  id text primary key,
  user_id uuid not null references junior.profiles (id) on delete cascade,
  kind text not null,
  title text not null,
  body text not null,
  date date not null,
  created_at timestamptz not null default now(),
  read boolean not null default false
);
alter table junior.notifications add column if not exists link text;

create table if not exists junior.notification_logs (
  id text primary key,
  at timestamptz not null default now(),
  mode text not null,
  user_id uuid references junior.profiles (id) on delete set null,
  target text not null,
  result text not null
);

create table if not exists junior.audit_logs (
  id text primary key,
  at timestamptz not null default now(),
  actor_id text not null,
  type text not null,
  target text not null,
  before text not null default '',
  after text not null default ''
);

create table if not exists junior.settings (
  id int primary key default 1 check (id = 1),
  data jsonb not null default '{}'
);
insert into junior.settings (id) values (1) on conflict do nothing;

create table if not exists junior.push_subscriptions (
  user_id uuid not null references junior.profiles (id) on delete cascade,
  endpoint text not null,
  subscription jsonb not null,
  primary key (user_id, endpoint)
);

-- ───────── 권한 확인 함수 ─────────
create or replace function junior.has_role(r text) returns boolean
language sql stable security definer set search_path = junior as $$
  select exists (select 1 from profiles where id = auth.uid() and active and r = any (roles));
$$;

create or replace function junior.is_admin() returns boolean
language sql stable security definer set search_path = junior as $$
  select exists (select 1 from profiles where id = auth.uid() and active and roles && array['admin', 'super']);
$$;

-- 관리자가 발급한 활성 계정(프로필이 있는 교사)인지. 스스로 가입한 계정은 프로필이 없으므로 false
create or replace function junior.is_member() returns boolean
language sql stable security definer set search_path = junior as $$
  select exists (select 1 from profiles where id = auth.uid() and active);
$$;

create or replace function junior.my_group() returns int
language sql stable security definer set search_path = junior as $$
  select "group" from profiles where id = auth.uid();
$$;

create or replace function junior.teaches(cid text) returns boolean
language sql stable security definer set search_path = junior as $$
  select exists (select 1 from teacher_assignments a join profiles p on p.id = a.user_id where a.user_id = auth.uid() and p.active and a.class_id = cid);
$$;

create or replace function junior.teaches_student(sid text) returns boolean
language sql stable security definer set search_path = junior as $$
  select exists (select 1 from students s join teacher_assignments a on a.class_id = s.class_id join profiles p on p.id = a.user_id where s.id = sid and a.user_id = auth.uid() and p.active);
$$;

-- ───────── 계정 보호 트리거 ─────────
-- 본인은 알림 허용·비밀번호 변경 플래그만 바꿀 수 있고, 최고 관리자 계정은 목사님(owner)만 바꿀 수 있다.
create or replace function junior.guard_profile() returns trigger
language plpgsql security definer set search_path = junior as $$
begin
  if auth.uid() is null then return new; end if;            -- 서비스 키(서버)는 통과
  if 'owner' = any (old.roles) and auth.uid() <> old.id then
    raise exception '목사님 계정은 변경할 수 없습니다.';
  end if;
  if 'super' = any (old.roles) and auth.uid() <> old.id and not has_role('owner') then
    raise exception '최고 관리자 계정은 목사님만 변경할 수 있습니다.';
  end if;
  if new.roles is distinct from old.roles and (new.roles && array['super', 'owner'] or old.roles && array['super', 'owner']) and not has_role('owner') then
    raise exception '최고 관리자 권한은 목사님만 부여하거나 해제할 수 있습니다.';
  end if;
  if not is_admin() or (new.roles is distinct from old.roles and not has_role('super')) then
    new.roles := old.roles;
  end if;
  if not is_admin() then
    new.login_id := old.login_id; new.name := old.name; new."group" := old."group";
    new.title := old.title; new.active := old.active; new.admin_scope := old.admin_scope;
    new.birth_date := old.birth_date; new.birth_lunar := old.birth_lunar;
  end if;
  return new;
end $$;

drop trigger if exists guard_profile on junior.profiles;
create trigger guard_profile before update on junior.profiles for each row execute function junior.guard_profile();

-- 담당 교사는 학생의 사진·생년월일·성별·연락처를 바꿀 수 있다. 이름·반·상태는 관리자만.
create or replace function junior.guard_student() returns trigger
language plpgsql security definer set search_path = junior as $$
begin
  if auth.uid() is null or is_admin() then return new; end if;
  new.name := old.name; new.class_id := old.class_id; new.status := old.status;
  return new;
end $$;

drop trigger if exists guard_student on junior.students;
create trigger guard_student before update on junior.students for each row execute function junior.guard_student();

-- 심방 답변은 최고 관리자만 쓰고 고친다. 노트 본문·사유는 작성자(또는 관리자)만 바꾼다.
create or replace function junior.guard_note() returns trigger
language plpgsql security definer set search_path = junior as $$
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    if not has_role('super') then new.reply := null; new.reply_by := null; new.reply_at := null; end if;
    return new;
  end if;
  if not has_role('super') then
    new.reply := old.reply; new.reply_by := old.reply_by; new.reply_at := old.reply_at;
  elsif new.reply is distinct from old.reply then
    new.reply_by := case when new.reply is null then null else auth.uid() end;
    new.reply_at := case when new.reply is null then null else now() end;
  end if;
  if old.author_id <> auth.uid() and not is_admin() then
    new.content := old.content; new.reason := old.reason;
  end if;
  new.author_id := old.author_id; new.student_id := old.student_id;
  return new;
end $$;

drop trigger if exists guard_note on junior.visit_notes;
create trigger guard_note before insert or update on junior.visit_notes for each row execute function junior.guard_note();

-- ───────── RLS ─────────
alter table junior.profiles enable row level security;
alter table junior.classes enable row level security;
alter table junior.teacher_assignments enable row level security;
alter table junior.students enable row level security;
alter table junior.student_marks enable row level security;
alter table junior.teacher_marks enable row level security;
alter table junior.sessions enable row level security;
alter table junior.visit_notes enable row level security;
alter table junior.notifications enable row level security;
alter table junior.notification_logs enable row level security;
alter table junior.audit_logs enable row level security;
alter table junior.settings enable row level security;
alter table junior.push_subscriptions enable row level security;

-- 이름·담당 표시를 위해 등록된 교사는 프로필·반·배정을 읽을 수 있다. (본인 프로필은 비활성이어도 읽어서 '사용 중지' 안내를 띄운다)
drop policy if exists profiles_read on junior.profiles;
create policy profiles_read on junior.profiles for select to authenticated using (id = auth.uid() or is_member());
drop policy if exists profiles_update on junior.profiles;
create policy profiles_update on junior.profiles for update to authenticated using (id = auth.uid() or is_admin()) with check (id = auth.uid() or is_admin());

drop policy if exists classes_read on junior.classes;
create policy classes_read on junior.classes for select to authenticated using (is_member());
drop policy if exists classes_write on junior.classes;
create policy classes_write on junior.classes for all to authenticated using (is_admin()) with check (is_admin());

drop policy if exists assign_read on junior.teacher_assignments;
create policy assign_read on junior.teacher_assignments for select to authenticated using (is_member());
drop policy if exists assign_write on junior.teacher_assignments;
create policy assign_write on junior.teacher_assignments for all to authenticated using (is_admin()) with check (is_admin());

-- 일반 교사는 담당 반 학생만 볼 수 있다.
drop policy if exists students_read on junior.students;
create policy students_read on junior.students for select to authenticated using (is_admin() or teaches(class_id));
drop policy if exists students_insert on junior.students;
create policy students_insert on junior.students for insert to authenticated with check (is_admin());
drop policy if exists students_update on junior.students;
create policy students_update on junior.students for update to authenticated using (is_admin() or teaches(class_id)) with check (is_admin() or teaches(class_id));
drop policy if exists students_delete on junior.students;
create policy students_delete on junior.students for delete to authenticated using (is_admin());

drop policy if exists smarks_all on junior.student_marks;
create policy smarks_all on junior.student_marks for all to authenticated
  using (is_admin() or teaches_student(student_id)) with check (is_admin() or teaches_student(student_id));

-- 부장교사는 자기 부서 교사(본인 포함)만, 교사는 본인 기록만 읽는다.
drop policy if exists tmarks_read on junior.teacher_marks;
create policy tmarks_read on junior.teacher_marks for select to authenticated
  using (is_admin() or teacher_id = auth.uid() or (has_role('head') and (select "group" from junior.profiles p where p.id = teacher_id) = my_group()));
drop policy if exists tmarks_write on junior.teacher_marks;
create policy tmarks_write on junior.teacher_marks for all to authenticated
  using (is_admin() or (has_role('head') and (select "group" from junior.profiles p where p.id = teacher_id) = my_group()))
  with check (is_admin() or (has_role('head') and (select "group" from junior.profiles p where p.id = teacher_id) = my_group()));

drop policy if exists sessions_read on junior.sessions;
create policy sessions_read on junior.sessions for select to authenticated using (is_member());
drop policy if exists sessions_write on junior.sessions;
create policy sessions_write on junior.sessions for all to authenticated
  using (is_admin() or (target like 'class:%' and teaches(substr(target, 7))) or (has_role('head') and target = 'group:' || my_group()))
  with check (is_admin() or (target like 'class:%' and teaches(substr(target, 7))) or (has_role('head') and target = 'group:' || my_group()));

drop policy if exists notes_read on junior.visit_notes;
create policy notes_read on junior.visit_notes for select to authenticated using (is_admin() or teaches_student(student_id));
drop policy if exists notes_insert on junior.visit_notes;
create policy notes_insert on junior.visit_notes for insert to authenticated with check (author_id = auth.uid() and (is_admin() or teaches_student(student_id)));
drop policy if exists notes_update on junior.visit_notes;
create policy notes_update on junior.visit_notes for update to authenticated using (author_id = auth.uid() or is_admin()) with check (author_id = auth.uid() or is_admin());

drop policy if exists notif_read on junior.notifications;
create policy notif_read on junior.notifications for select to authenticated using (user_id = auth.uid() or is_admin());
drop policy if exists notif_update on junior.notifications;
create policy notif_update on junior.notifications for update to authenticated using (user_id = auth.uid() or is_admin()) with check (user_id = auth.uid() or is_admin());
drop policy if exists notif_insert on junior.notifications;
create policy notif_insert on junior.notifications for insert to authenticated with check (is_admin());

drop policy if exists nlogs_all on junior.notification_logs;
create policy nlogs_all on junior.notification_logs for all to authenticated using (is_admin()) with check (is_admin());

drop policy if exists audit_read on junior.audit_logs;
create policy audit_read on junior.audit_logs for select to authenticated using (has_role('super') or (is_admin() and type not like '심방%')); -- 일반 관리자에게는 심방 관련 이력을 숨긴다
drop policy if exists audit_insert on junior.audit_logs;
create policy audit_insert on junior.audit_logs for insert to authenticated with check (actor_id = auth.uid()::text and is_member());
drop policy if exists audit_update on junior.audit_logs;
create policy audit_update on junior.audit_logs for update to authenticated using (false);

drop policy if exists settings_read on junior.settings;
create policy settings_read on junior.settings for select to authenticated using (is_member());
drop policy if exists settings_write on junior.settings;
create policy settings_write on junior.settings for all to authenticated using (is_admin()) with check (is_admin());

drop policy if exists push_own on junior.push_subscriptions;
create policy push_own on junior.push_subscriptions for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ───────── 교사별 메세지 전달 (2026-11-18) ─────────
-- 1) 메세지 본문 (여러 명에게 보내도 1건)
create table if not exists junior.teacher_messages (
  id text primary key,
  title text not null check (char_length(title) between 1 and 50),
  body text not null default '' check (char_length(body) <= 5000),
  images text[] not null default '{}',          -- 저장소 경로: {메세지id}/{번호}.jpg
  links jsonb not null default '[]',            -- [{ "url": "https://…", "label": "…" }]
  sender_id uuid references junior.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

-- 2) 받는 사람과 읽음 기록 (교사마다 1줄)
create table if not exists junior.teacher_message_recipients (
  message_id text not null references junior.teacher_messages (id) on delete cascade,
  user_id uuid not null references junior.profiles (id) on delete cascade,
  read_at timestamptz,
  primary key (message_id, user_id)
);
create index if not exists tmr_user_idx on junior.teacher_message_recipients (user_id);

alter table junior.teacher_messages enable row level security;
alter table junior.teacher_message_recipients enable row level security;

-- 받는 사람인지 확인 (정책 안에서 서로 참조하며 무한 반복되지 않도록 함수로 분리)
create or replace function junior.receives_message(mid text) returns boolean
language sql stable security definer set search_path = junior as $$
  select exists (select 1 from teacher_message_recipients r join profiles p on p.id = r.user_id where r.message_id = mid and r.user_id = auth.uid() and p.active);
$$;

-- 메세지: 관리자는 전부, 교사는 자기에게 온 것만 읽는다. 보내기·삭제는 관리자만.
drop policy if exists tmsg_read on junior.teacher_messages;
create policy tmsg_read on junior.teacher_messages for select to authenticated using (is_admin() or receives_message(id));
drop policy if exists tmsg_insert on junior.teacher_messages;
create policy tmsg_insert on junior.teacher_messages for insert to authenticated with check (is_admin());
drop policy if exists tmsg_delete on junior.teacher_messages;
create policy tmsg_delete on junior.teacher_messages for delete to authenticated using (is_admin());

-- 받는 사람: 관리자는 전부, 교사는 본인 줄만 읽는다. 교사는 본인 줄의 '읽은 시각'만 바꿀 수 있다.
drop policy if exists tmr_read on junior.teacher_message_recipients;
create policy tmr_read on junior.teacher_message_recipients for select to authenticated using (is_admin() or (user_id = auth.uid() and is_member()));
drop policy if exists tmr_insert on junior.teacher_message_recipients;
create policy tmr_insert on junior.teacher_message_recipients for insert to authenticated with check (is_admin());
drop policy if exists tmr_delete on junior.teacher_message_recipients;
create policy tmr_delete on junior.teacher_message_recipients for delete to authenticated using (is_admin());
drop policy if exists tmr_update on junior.teacher_message_recipients;
create policy tmr_update on junior.teacher_message_recipients for update to authenticated
  using (user_id = auth.uid() and is_member()) with check (user_id = auth.uid() and is_member());
revoke update on junior.teacher_message_recipients from authenticated;
grant update (read_at) on junior.teacher_message_recipients to authenticated;

-- 3) 사진 저장소: 비공개, 장당 500KB, 사진 형식만
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('junior-message-images', 'junior-message-images', false, 512000, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = false, file_size_limit = 512000, allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists junior_msgimg_read on storage.objects;
create policy junior_msgimg_read on storage.objects for select to authenticated
  using (bucket_id = 'junior-message-images' and (junior.is_admin() or junior.receives_message((storage.foldername(name))[1])));
drop policy if exists junior_msgimg_insert on storage.objects;
create policy junior_msgimg_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'junior-message-images' and junior.is_admin());
drop policy if exists junior_msgimg_delete on storage.objects;
create policy junior_msgimg_delete on storage.objects for delete to authenticated
  using (bucket_id = 'junior-message-images' and junior.is_admin());

-- 2026-11-18 메세지 내용 5,000자로 늘림 (이미 만든 표용)
alter table junior.teacher_messages drop constraint if exists teacher_messages_body_check;
alter table junior.teacher_messages add constraint teacher_messages_body_check check (char_length(body) <= 5000);

-- ───────── 메세지 회수 / 삭제 분리 (2026-11-18) ─────────
alter table junior.teacher_messages add column if not exists hidden_at timestamptz;
alter table junior.teacher_message_recipients add column if not exists deleted_at timestamptz;

-- 관리자는 메세지를 숨김 처리(수정)할 수 있다
drop policy if exists tmsg_update on junior.teacher_messages;
create policy tmsg_update on junior.teacher_messages for update to authenticated using (is_admin()) with check (is_admin());

-- 교사는 본인 줄의 '읽은 시각'과 '지운 시각'만 바꿀 수 있다
revoke update on junior.teacher_message_recipients from authenticated;
grant update (read_at, deleted_at) on junior.teacher_message_recipients to authenticated;

-- 교사가 지운 메세지는 본문·사진도 더 이상 열 수 없게 한다
create or replace function junior.receives_message(mid text) returns boolean
language sql stable security definer set search_path = junior as $$
  select exists (select 1 from teacher_message_recipients r join profiles p on p.id = r.user_id where r.message_id = mid and r.user_id = auth.uid() and r.deleted_at is null and p.active);
$$;

-- ───────── 심방노트 대화 (2026-11-23) ─────────

create table if not exists junior.note_comments (
  id text primary key,
  note_id text not null references junior.visit_notes (id) on delete cascade,
  author_id uuid not null references junior.profiles (id),
  body text not null check (char_length(body) between 1 and 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz
);
create index if not exists note_comments_note_idx on junior.note_comments (note_id, created_at);
alter table junior.note_comments enable row level security;

-- 그 심방노트를 볼 수 있는 사람인지 (최고 관리자 또는 그 학생 반 교사. 일반 관리자는 볼 수 없다)
create or replace function junior.sees_note(nid text) returns boolean
language sql stable security definer set search_path = junior as $$
  select has_role('super') or exists (select 1 from visit_notes n where n.id = nid and teaches_student(n.student_id));
$$;

drop policy if exists ncom_read on junior.note_comments;
create policy ncom_read on junior.note_comments for select to authenticated using (sees_note(note_id));
drop policy if exists ncom_insert on junior.note_comments;
create policy ncom_insert on junior.note_comments for insert to authenticated
  with check (author_id = auth.uid() and is_member() and (has_role('super') or exists (select 1 from visit_notes n where n.id = note_id and teaches_student(n.student_id))));
drop policy if exists ncom_update on junior.note_comments;
create policy ncom_update on junior.note_comments for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());
drop policy if exists ncom_delete on junior.note_comments;
create policy ncom_delete on junior.note_comments for delete to authenticated using (author_id = auth.uid());

-- ───────── 캘린더 (2026-12-28) ─────────
create table if not exists junior.calendar_events (
  id text primary key,
  title text not null check (char_length(title) between 1 and 40),
  category text not null default 'event' check (char_length(category) <= 20), -- 태그. 이름은 앱(src/lib/calendar.ts)에서 정한다
  place text check (place is null or char_length(place) <= 40),
  memo text check (memo is null or char_length(memo) <= 1000),
  start_date date not null,
  end_date date not null,
  start_time time, -- 비어 있으면 하루 종일
  end_time time,
  created_by uuid references junior.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_date >= start_date),
  check (end_time is null or start_time is not null),
  check (start_date <> end_date or end_time is null or end_time > start_time)
);
alter table junior.calendar_events add column if not exists series_id text; -- 매주·매월 반복으로 함께 만든 일정끼리 같은 값
create index if not exists calendar_events_date_idx on junior.calendar_events (start_date, end_date);
alter table junior.calendar_events enable row level security;

-- 보기: 로그인한 모든 교사·관리자 / 등록·수정·삭제: 관리자(일반 '운영'·최고)만
drop policy if exists calendar_read on junior.calendar_events;
create policy calendar_read on junior.calendar_events for select to authenticated using (junior.is_member());
drop policy if exists calendar_write on junior.calendar_events;
create policy calendar_write on junior.calendar_events for all to authenticated using (junior.is_admin()) with check (junior.is_admin());

-- ───────── 표 접근 권한 ─────────
-- 새 스키마에는 표 권한이 자동으로 붙지 않아 직접 준다. 실제로 보이는 줄은 위의 RLS 정책이 정한다.
-- 로그인하지 않은 사용자(anon)는 스키마를 볼 수만 있고(Data API 노출에 필요) 표 권한은 없다.
grant usage on schema junior to anon, authenticated, service_role;
grant select, insert, update, delete on all tables in schema junior to authenticated;
grant all on all tables in schema junior to service_role;
revoke all on all tables in schema junior from anon;
grant execute on all functions in schema junior to authenticated, service_role;
grant all on all sequences in schema junior to authenticated, service_role;
-- 교사는 메세지 수신 줄의 '읽은 시각'과 '지운 시각'만 바꿀 수 있다 (위의 전체 권한보다 뒤에 와야 한다)
revoke update on junior.teacher_message_recipients from authenticated;
grant update (read_at, deleted_at) on junior.teacher_message_recipients to authenticated;

-- ───────── 출석 실시간 반영 ─────────
do $$
declare t text;
begin
  foreach t in array array['student_marks', 'teacher_marks', 'sessions'] loop
    if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'junior' and tablename = t) then
      execute format('alter publication supabase_realtime add table junior.%I', t);
    end if;
  end loop;
end $$;

-- ───────── 반 편성 ─────────
-- 1부: 1·2·3학년 4개 반씩, 2부: 1·2·3학년 3개 반씩, 새친구반은 부마다 1개 (모두 23개).
-- 반이 하나도 없을 때만 넣는다. 다시 실행해도 관리자가 지운 반이 되살아나지 않는다.
-- 반을 더할 때는 관리자 화면 '그룹·반 관리 → 반 추가'를 쓴다.
insert into junior.classes (id, "group", grade, no)
select v.* from (
  select format('g%s-%s-%s', g, gr, n), g, gr, n
  from generate_series(1, 2) g, generate_series(1, 3) gr, generate_series(1, 4) n
  where n <= case when g = 1 then 4 else 3 end
  union all
  select format('g%s-new', g), g, 0, 1 from generate_series(1, 2) g
) v
where not exists (select 1 from junior.classes);

commit;

-- 확인용: 처음 실행했을 때 표 17개, 반 23개(일반 21 + 새친구 2)가 나오면 완료
select count(*) as "만들어진 표", (select count(*) from junior.classes) as "반" from pg_tables where schemaname = 'junior';

-- ───────── 화면 선택 배경이미지 (2027-01-02) ─────────
--  * 보기: 로그인한 교사·관리자
--  * 올리기·바꾸기·삭제: 계정 총괄(owner)만

create table if not exists junior.theme_background (
  id int primary key default 1 check (id = 1),
  image text not null check (image ~ '^data:image/(jpeg|png|webp);base64,' and length(image) <= 720000),
  width int not null check (width > 0),
  height int not null check (height > 0),
  bytes int not null check (bytes > 0),
  updated_at timestamptz not null default now()
);
alter table junior.theme_background enable row level security;
revoke all on junior.theme_background from public, anon, authenticated;
grant select, insert, update, delete on junior.theme_background to authenticated;

drop policy if exists theme_bg_read on junior.theme_background;
create policy theme_bg_read on junior.theme_background for select to authenticated using (junior.is_member());
drop policy if exists theme_bg_insert on junior.theme_background;
create policy theme_bg_insert on junior.theme_background for insert to authenticated with check (junior.is_member() and junior.has_role('owner'));
drop policy if exists theme_bg_update on junior.theme_background;
create policy theme_bg_update on junior.theme_background for update to authenticated
  using (junior.is_member() and junior.has_role('owner')) with check (junior.is_member() and junior.has_role('owner'));
drop policy if exists theme_bg_delete on junior.theme_background;
create policy theme_bg_delete on junior.theme_background for delete to authenticated using (junior.is_member() and junior.has_role('owner'));

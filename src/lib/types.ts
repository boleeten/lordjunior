export type Role = "teacher" | "head" | "admin" | "super" | "owner";
export type Mark = "P" | "A"; // 출석 / 결석 (값이 없으면 미확인)
export type Gender = "남" | "여";
export type StudentStatus = "등록" | "새친구" | "장결자" | "교회이동" | "졸업" | "진급예정";
/** 진급예정: 다음 학년도에 첫 학년으로 올라올 학생. 미리 첫 학년 반을 정해 두지만 출석·집계·교사 화면에는 나오지 않는다 */
export const isPreRegistered = (s: StudentStatus) => s === "진급예정";
/** 재적(등록) 학생: 전체 인원·부별 인원·출석률 집계 대상. 새친구는 재적에 넣지 않는다 */
export const isEnrolled = (s: StudentStatus) => s === "등록";
/** 반 출석부에 오르는 학생: 등록 + 새친구 (새친구반 출석체크·3주 연속 출석 판단) */
export const attendsClass = (s: StudentStatus) => s === "등록" || s === "새친구";
export type AssignKind = "담임" | "보조";

export interface User {
  id: string;
  loginId: string;
  name: string;
  password: string; // 데모 모드 전용. Supabase 모드에서는 사용하지 않는다.
  roles: Role[];
  group: 1 | 2 | null;
  title?: string; // 목사님, 행정팀장 등
  active: boolean;
  mustChangePassword: boolean;
  pushAllowed: boolean;
  adminScope?: string;
  birthDate?: string | null; // 교사 생년월일 YYYY-MM-DD (birthLunar면 음력 날짜)
  birthLunar?: boolean;
}

export interface ClassRoom {
  id: string;
  group: 1 | 2;
  grade: number;
  no: number;
  capacity: number;
}

export interface Assignment {
  userId: string;
  classId: string;
  kind: AssignKind;
}

export interface Student {
  id: string;
  name: string;
  /** 성별. 예전에 등록한 학생은 비어 있을 수 있다 */
  gender?: Gender | null;
  /** 생년월일 YYYY-MM-DD. 비어 있을 수 있다 */
  birthDate?: string | null;
  classId: string;
  status: StudentStatus;
  /** 학생 전화번호. 2026-12-18부터 화면·Excel·구글 시트에 보이지 않는다 (저장된 값은 그대로 둔다) */
  phone: string;
  guardianPhone: string;
  guardianRel: string;
  /** 형제자매 학생 이름. 직접 적는다 (예: "김하준, 김하은"). 없으면 빈 값 */
  siblings: string;
  /** 알레르기 (예: "우유, 땅콩"). 없으면 빈 값 */
  allergy: string;
  /** 받은 상 id (config/awards.ts). 여러 개면 받은 순서대로 쉼표로 잇는다 (예: "joseph,david"). 없으면 비어 있다 */
  award?: string | null;
  photo?: string;
}

export interface SessionState {
  completed: boolean;
  savedAt: string; // ISO
  savedBy: string;
}

export interface Note {
  id: string;
  studentId: string;
  date: string; // 주일
  reason: string | null;
  content: string;
  authorId: string;
  createdAt: string;
  /** 최고 관리자의 심방 답변 */
  reply?: string | null;
  replyBy?: string | null;
  replyAt?: string | null;
}

/** 심방노트 아래 대화 한 줄 (목사님 답변 · 교사 답글) */
export interface NoteComment {
  id: string;
  noteId: string;
  authorId: string;
  body: string;
  createdAt: string;
  updatedAt?: string | null;
}

export interface AppNotification {
  id: string;
  userId: string;
  kind: "student" | "teacher" | "reply" | "message";
  title: string;
  body: string;
  date: string; // 대상 주일
  createdAt: string;
  read: boolean;
  /** 누르면 이동할 화면. 없으면 해당 주일 출석체크 화면 */
  link?: string | null;
}

export interface NotifLog {
  id: string;
  at: string;
  mode: "자동" | "수동";
  userId: string;
  target: string;
  result: "성공" | "실패" | "권한 미허용";
}

export interface AuditLog {
  id: string;
  at: string;
  actorId: string;
  type: string;
  target: string;
  before: string;
  after: string;
}

export interface MessageLink {
  url: string;
  label?: string;
}

/** 관리자가 교사에게 보내는 메세지. 여러 명에게 보내도 1건이다 */
export interface TeacherMessage {
  id: string;
  title: string;
  body: string;
  /** Supabase 모드: 저장소 경로(`${id}/1.jpg`), 데모 모드: data URL */
  images: string[];
  links: MessageLink[];
  senderId: string | null;
  createdAt: string;
  /** 관리자가 '삭제'한 시각. 관리자 목록에서만 숨기고 교사는 계속 본다 */
  hiddenAt?: string | null;
}

/** 받는 사람별 읽음 기록 */
export interface MessageReceipt {
  messageId: string;
  userId: string;
  readAt: string | null;
  /** 교사가 자기 메세지함에서 지운 시각 */
  deletedAt?: string | null;
}

export interface Settings {
  year: number;
  studentNotifyTime: string;
  studentNotifyOn: boolean;
  teacherNotifyTime: string;
  teacherNotifyOn: boolean;
  sheetLastSuccess: string | null;
  sheetLastFail: string | null;
  sheetSyncCount: number;
  sheetFailCount: number;
  /** 동기화할 구글 시트 파일 ID (교사 공유용 출석대장 / 관리자 전용) */
  sheetSharedId?: string | null;
  sheetPrivateId?: string | null;
  /** 계정 삭제 권한을 받은 사용자 ID (계정 총괄은 항상 가능) */
  accountDeleters?: string[];
  lastBackup: string | null;
}

/** 유년부 일정 (관리자가 등록, 교사는 보기만) */
export interface CalendarEvent {
  id: string;
  title: string;
  /** 태그 id (lib/calendar.ts 의 EVENT_TAGS) */
  category: string;
  place: string | null;
  memo: string | null;
  startDate: string;
  endDate: string;
  /** "HH:MM". 비어 있으면 하루 종일 */
  startTime: string | null;
  endTime: string | null;
  /** 반복으로 함께 만든 일정끼리 같은 값. 앞부분이 반복 종류다 (lib/calendar.ts 의 seriesText) */
  seriesId?: string | null;
  createdBy: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface Data {
  version: number;
  users: User[];
  classes: ClassRoom[];
  assignments: Assignment[];
  students: Student[];
  /** key: `${date}|${studentId}` */
  studentMarks: Record<string, Mark>;
  /** key: `${date}|${userId}` */
  teacherMarks: Record<string, Mark>;
  /** key: `${date}|class:${classId}` 또는 `${date}|group:${1|2}` */
  sessions: Record<string, SessionState>;
  notes: Note[];
  notifications: AppNotification[];
  notifLogs: NotifLog[];
  audits: AuditLog[];
  /** 교사별 메세지 (최신순) */
  messages?: TeacherMessage[];
  /** 심방노트 대화 */
  comments?: NoteComment[];
  receipts?: MessageReceipt[];
  /** 캘린더 일정 */
  events?: CalendarEvent[];
  settings: Settings;
}

export const REASONS = ["질병", "가족 행사·여행", "늦잠", "연락 안 됨", "기타"] as const;

// 학생에게 지정하는 상 목록 (가안, 2026-12-17).
// DB 에는 id 만 저장하므로 label(상 이름)과 순서는 언제든 바꿔도 된다.
// 이미 쓰인 id 는 다른 상에 다시 쓰지 않는다. 상을 빼면 그 상을 받은 학생은 상 표시가 사라진다.
export const AWARDS = [
  { id: "mvp", label: "MVP" },
  { id: "promise", label: "하나님과 약속 지켰상" },
  { id: "qt", label: "큐티열심상" },
  { id: "praise", label: "찬양열심상" },
  { id: "memory", label: "암송상" },
  { id: "bible", label: "성경읽기상" },
  { id: "smile", label: "예수님 닮은 미소상" },
  { id: "order", label: "질서 지킴이상" },
  { id: "neighbor", label: "이웃사랑상" },
  { id: "prayer", label: "두 손 모아 기도상" },
] as const;

/** 상 이름. 지정하지 않았거나 목록에 없는 상이면 null */
export const awardName = (id?: string | null): string | null => AWARDS.find((a) => a.id === id)?.label ?? null;

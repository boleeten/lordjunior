// 학생에게 지정하는 상 목록 (2026-12-18 목록. 처음 가안의 id: mvp, promise, qt, praise, memory, bible, smile, order, neighbor, prayer 는 다시 쓰지 않는다).
// DB 에는 id 만 저장하므로 label(상 이름)과 순서는 언제든 바꿔도 된다.
// 이미 쓰인 id 는 다른 상에 다시 쓰지 않는다. 상을 빼면 그 상을 받은 학생은 상 표시가 사라진다.
export const AWARDS = [
  { id: "joseph", label: "요셉상" },
  { id: "david", label: "다윗상" },
  { id: "solomon", label: "솔로몬상" },
  { id: "peter", label: "베드로상" },
  { id: "moses", label: "모세상" },
  { id: "noah", label: "노아상" },
  { id: "hosanna", label: "호산나상" },
  { id: "mary", label: "마리아상" },
  { id: "lamb", label: "어린양상" },
  { id: "daniel", label: "다니엘상" },
  { id: "jonah", label: "요나상" },
] as const;

/** 저장된 값("joseph,david")에서 목록에 있는 상만 받은 순서대로 */
export const awardList = (value?: string | null) =>
  [...new Set((value ?? "").split(","))].flatMap((id) => AWARDS.filter((a) => a.id === id));

/** 상 이름. 여러 개면 "요셉상, 다윗상". 지정하지 않았거나 목록에 없는 상이면 null */
export const awardName = (value?: string | null): string | null => awardList(value).map((a) => a.label).join(", ") || null;

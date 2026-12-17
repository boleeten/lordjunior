import { useEffect, useState } from "react";
import { AWARDS } from "../config/awards";
import type { Student } from "../lib/types";
import { Avatar, AwardBadge, Button, Icon, Sheet } from "../ui";

/**
 * 상 선택 시트. 심방노트 시트(Figma 112:838)와 같은 짜임: 머리줄 → 제목 → 선택 칩 → 취소·확인 버튼.
 * '정보 수정' 시트 위에 겹쳐 열리며, 고른 상은 그 시트에서 저장을 눌러야 저장된다.
 */
export function AwardSheet({ student, value, onPick, onClose }: { student: Student; value: string | null; onPick: (award: string | null) => void; onClose: () => void }) {
  const [pick, setPick] = useState(value);
  // ESC 는 이 시트만 닫고, 아래에 열린 '정보 수정' 시트는 그대로 둔다
  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      if (e.key !== "Escape") return;
      e.stopImmediatePropagation();
      onClose();
    };
    window.addEventListener("keydown", h, true);
    return () => window.removeEventListener("keydown", h, true);
  }, [onClose]);
  const chip = (id: string | null, label: string) => (
    <button key={id ?? "none"} type="button" role="radio" aria-checked={pick === id} className={`chip ${pick === id ? "on" : ""}`} onClick={() => setPick(id)}>{label}</button>
  );
  return (
    <Sheet onClose={onClose}>
      <div className="row g12">
        <Avatar name={student.name} photo={student.photo} />
        <div className="col g2 grow" style={{ minWidth: 0 }}>
          <strong className="t-lg b ellipsis">{student.name}</strong>
          <span className="muted">상 선택</span>
        </div>
        <AwardBadge award={pick} />
      </div>
      <span className="label">상 (하나만 선택)</span>
      <div className="row wrap g8" role="radiogroup" aria-label="상">
        {chip(null, "상 없음")}
        {AWARDS.map((a) => chip(a.id, a.label))}
      </div>
      <p className="row g6 t-xs muted"><Icon name="info" size={14} />선택한 뒤 정보 수정 화면에서 저장을 눌러야 저장됩니다.</p>
      <div className="row g8">
        <Button variant="outline" size="l" onClick={onClose}>취소</Button>
        <Button size="l" className="grow" onClick={() => { onPick(pick); onClose(); }}>선택 완료</Button>
      </div>
    </Sheet>
  );
}

import { useEffect, useState } from "react";
import { AWARDS, awardList } from "../config/awards";
import { Avatar, Button, Icon, Modal, Sheet } from ".";

/**
 * 상 선택 레이어 (여러 개 선택). 교사 앱은 하단 시트, 관리자(modal)는 가운데 팝업으로 열리고 안의 짜임은 같다.
 * 심방노트 시트(Figma 112:838)와 같은 짜임: 머리줄 → 제목 → 선택 칩 → 취소·확인 버튼.
 * 학생 정보 수정 레이어 위에 겹쳐 열리며, 고른 상은 그 레이어에서 저장을 눌러야 저장된다.
 */
export function AwardSheet({ name, photo, value, modal, onPick, onClose }: { name: string; photo?: string; modal?: boolean; value: string | null; onPick: (award: string | null) => void; onClose: () => void }) {
  const [pick, setPick] = useState<string[]>(() => awardList(value).map((a) => a.id));
  // ESC 는 이 레이어만 닫고, 아래에 열린 정보 수정 레이어는 그대로 둔다
  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      if (e.key !== "Escape") return;
      e.stopImmediatePropagation();
      onClose();
    };
    window.addEventListener("keydown", h, true);
    return () => window.removeEventListener("keydown", h, true);
  }, [onClose]);
  // 누를 때마다 더하거나 뺀다. '상 없음'은 모두 지운다
  const chip = (label: string, on: boolean, onClick: () => void) => (
    <button key={label} type="button" aria-pressed={on} className={`chip ${on ? "on" : ""}`} onClick={onClick}>{label}</button>
  );
  const body = (
    <>
      <div className="row g12">
        <Avatar name={name} photo={photo} />
        <div className="col g2 grow" style={{ minWidth: 0 }}>
          <strong className="t-lg b ellipsis">{name}</strong>
          {!modal && <span className="muted">상 선택</span>}
        </div>
        {pick.length > 0 && <span className="badge award"><span aria-hidden>🏆</span>{pick.length}개</span>}
      </div>
      <span className="label">상 (여러 개 선택 가능)</span>
      <div className="row wrap g8" role="group" aria-label="상">
        {chip("상 없음", pick.length === 0, () => setPick([]))}
        {AWARDS.map((a) => chip(a.label, pick.includes(a.id), () => setPick((p) => (p.includes(a.id) ? p.filter((x) => x !== a.id) : [...p, a.id]))))}
      </div>
      <p className="row g6 t-xs muted"><Icon name="info" size={14} />선택 완료 후 저장을 눌러야 반영됩니다.</p>
    </>
  );
  const done = () => { onPick(pick.join(",") || null); onClose(); };
  if (modal)
    return <Modal title="상 선택" onClose={onClose} footer={<><Button variant="outline" onClick={onClose}>취소</Button><Button onClick={done}>선택 완료</Button></>}>{body}</Modal>;
  return (
    <Sheet onClose={onClose}>
      {body}
      <div className="row g8">
        <Button variant="outline" size="l" onClick={onClose}>취소</Button>
        <Button size="l" className="grow" onClick={done}>선택 완료</Button>
      </div>
    </Sheet>
  );
}

// 유년부 설정. 이 저장소는 유년부 전용이다 (다른 부서는 각자 별도 저장소·배포를 쓴다).
// 앱(브라우저)과 서버 함수(api/*.js)가 함께 쓰므로 일반 JS 로 둔다. 타입은 departments.d.ts.
//
// grades.value : DB 에 저장되는 학년 숫자. 0 은 새친구반 전용이라 쓰지 않는다.
// grades.label : 화면에 보이는 이름 (예: "1학년")
// grades.short : 반 줄임 표기 앞부분 (예: "1" → "1-1반")
// groups       : 운영하는 부 (1부·2부)

const JUNIOR = {
  church: "주님의교회",
  name: "유년부",
  appShort: "유년부출첵",
  groups: [1, 2],
  grades: [1, 2, 3].map((n) => ({ value: n, label: `${n}학년`, short: `${n}` })),
};

export function getDept() {
  return JUNIOR;
}

/** 학년 이름. 0 이면 새친구반, 설정에 없는 숫자면 "N학년" */
export function gradeLabel(dept, grade) {
  if (!grade) return "새친구반";
  return dept.grades.find((g) => g.value === grade)?.label ?? `${grade}학년`;
}

/** 반 줄임 표기: "1-1반" */
export function classShortLabel(dept, grade, no) {
  if (!grade) return "새친구반";
  const g = dept.grades.find((x) => x.value === grade);
  return `${g ? g.short : grade}-${no}반`;
}

/** 반 전체 표기: "1학년 1반" */
export function classLongLabel(dept, grade, no) {
  if (!grade) return "새친구반";
  return `${gradeLabel(dept, grade)} ${no}반`;
}

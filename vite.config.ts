import { defineConfig, loadEnv, type Plugin } from "vite";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import react from "@vitejs/plugin-react";
import { getDept, type Department } from "./src/config/departments.js";

// 빌드 시각(내 정보의 '앱 버전' 표시와 배포 순서 비교용). 코드 안에 넣으면 같은 코드라도 매번 다른 파일이 되므로 index.html 에만 넣는다.
const BUILD_ID = new Date().toISOString();

/** 파비콘 주소에 붙이는 번호: 아이콘 그림이 바뀌면 달라진다 */
const ICON_V = createHash("sha256").update(readFileSync(new URL("./public/icon.svg", import.meta.url))).digest("hex").slice(0, 8);

/** 앱 코드 번호: 화면 코드·스타일 파일 이름(내용으로 정해짐)을 모은 값. 앱 코드가 그대로면 다시 배포해도 같다. */
function codeId(bundle: object): string {
  const files = Object.keys(bundle).filter((f) => /\.(js|css)$/.test(f)).sort();
  return createHash("sha256").update(files.join("\n")).digest("hex").slice(0, 16);
}

/** 앱은 index.html 에 적힌 번호와 /version.json 을 비교해 새 버전이 나왔는지 안다 */
function versionFile(): Plugin {
  return {
    name: "version-file",
    apply: "build",
    enforce: "post",
    transformIndexHtml: {
      order: "post",
      handler: (_html, ctx) => [
        { tag: "meta", attrs: { name: "app-build", content: BUILD_ID }, injectTo: "head" },
        { tag: "meta", attrs: { name: "app-code", content: codeId(ctx.bundle ?? {}) }, injectTo: "head" },
      ],
    },
    generateBundle: {
      order: "post",
      handler(_options, bundle) {
        this.emitFile({ type: "asset", fileName: "version.json", source: JSON.stringify({ build: BUILD_ID, code: codeId(bundle) }) });
      },
    },
  };
}

/** 부서 이름을 index.html 과 홈 화면 앱 정보(manifest)에 넣는다 */
function deptBranding(dept: Department, supabaseUrl?: string): Plugin {
  const name = `${dept.church} ${dept.name} 출석관리`;
  const manifest = JSON.stringify(
    {
      name,
      short_name: dept.appShort,
      start_url: "/",
      scope: "/",
      display: "standalone",
      background_color: "#f5f7fa",
      theme_color: "#041c46",
      lang: "ko",
      icons: [
        { src: "/icon-192.png", sizes: "192x192", type: "image/png", purpose: "any" },
        { src: "/icon-512.png", sizes: "512x512", type: "image/png", purpose: "any" },
        { src: "/icon-512.png", sizes: "512x512", type: "image/png", purpose: "maskable" },
      ],
    },
    null,
    2,
  );
  return {
    name: "dept-branding",
    transformIndexHtml: (html) =>
      html
        .replaceAll("%APP_NAME%", name)
        .replaceAll("%APP_SHORT%", dept.appShort)
        .replaceAll("%ICON_V%", ICON_V)
        // 데이터 서버(Supabase)에 미리 연결해 두면 첫 요청이 빨라진다
        .replace("%SUPABASE_PRECONNECT%", supabaseUrl ? `<link rel="preconnect" href="${new URL(supabaseUrl).origin}" crossorigin />` : ""),
    configureServer(server) {
      server.middlewares.use("/manifest.webmanifest", (_req, res) => {
        res.setHeader("Content-Type", "application/manifest+json");
        res.end(manifest);
      });
    },
    generateBundle() {
      this.emitFile({ type: "asset", fileName: "manifest.webmanifest", source: manifest });
    },
  };
}

export default defineConfig(({ mode }) => {
  const env = { ...loadEnv(mode, process.cwd(), "VITE_"), ...process.env };
  const dept = getDept();
  return {
    plugins: [react(), versionFile(), deptBranding(dept, env.VITE_SUPABASE_URL)],
    server: { port: 5192 },
  };
});

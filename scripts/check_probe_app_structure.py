from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

PROJECT = ROOT / "project.yml"
README = ROOT / "README.md"
APP = ROOT / "src" / "probe" / "ValuationPNGProbeApp.swift"
CONTENT = ROOT / "src" / "probe" / "ContentView.swift"
LOADER = ROOT / "src" / "probe" / "PNGProbeLoader.swift"
PLIST = ROOT / "src" / "probe" / "Info.plist"


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def main() -> int:
    errors: list[str] = []

    required_files = [PROJECT, README, APP, CONTENT, LOADER, PLIST]
    for path in required_files:
        if not path.exists():
            errors.append(f"missing file: {path.relative_to(ROOT)}")

    if PROJECT.exists():
        project = read(PROJECT)
        for token in [
            "name: ValuationPNGProbe",
            "MARKETING_VERSION: 1.0.0",
            "CURRENT_PROJECT_VERSION: 1",
            "PRODUCT_BUNDLE_IDENTIFIER: io.github.qf666.valuationpngprobe",
        ]:
            if token not in project:
                errors.append(f"project.yml missing {token}")

    if APP.exists():
        app = read(APP)
        for token in [
            "struct ValuationPNGProbeApp: App",
            "WindowGroup",
            "ContentView()",
        ]:
            if token not in app:
                errors.append(f"ValuationPNGProbeApp.swift missing {token}")

    if CONTENT.exists():
        content = read(CONTENT)
        for token in [
            '@StateObject private var loader = PNGProbeLoader()',
            'TextField("基金代码"',
            'Picker("请求目标"',
            'Picker("会话模式"',
            'Picker("渲染模式"',
            'loader.runSingleRequest(',
            'loader.runSequentialStress(',
            'Image(uiImage: image)',
        ]:
            if token not in content:
                errors.append(f"ContentView.swift missing {token}")

    if LOADER.exists():
        loader = read(LOADER)
        for token in [
            'enum ProbeEndpoint: String, CaseIterable, Identifiable',
            'case directJ4',
            'case proxy',
            'enum ProbeSessionMode: String, CaseIterable, Identifiable',
            'case shared',
            'case ephemeral',
            'enum ProbeRenderMode: String, CaseIterable, Identifiable',
            'case downloadOnly',
            'case decodeAndDisplay',
            'func runSingleRequest(',
            'func runSequentialStress(',
            'https://j4.dfcfw.com/charts/pic6/',
            'https://bronze-fire.exe.xyz/fund-manager-ios/valuation-png/',
            'UIImage(data: data)',
        ]:
            if token not in loader:
                errors.append(f"PNGProbeLoader.swift missing {token}")

    if README.exists():
        readme = read(README)
        for token in [
            "# Valuation PNG Probe iOS",
            "直连 j4",
            "代理 bronze-fire.exe.xyz",
            "顺序 20 次请求",
        ]:
            if token not in readme:
                errors.append(f"README.md missing {token}")

    if errors:
        print("Probe app structure check failed:")
        for item in errors:
            print(f"- {item}")
        return 1

    print("Probe app structure check passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

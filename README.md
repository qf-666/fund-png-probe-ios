# Valuation PNG Probe iOS

一个独立的 iOS 诊断 App，用来验证基金估值 PNG 请求链路在真机上的行为。

## 核心能力

- 支持 **直连 j4**
- 支持 **代理 bronze-fire.exe.xyz**
- 支持 `URLSession.shared` / `ephemeral`
- 支持 **只下载** / **下载后解码显示**
- 支持单次请求与 **顺序 20 次请求**

## 页面说明

- 输入基金代码，默认 `110011`
- 选择请求目标、会话模式、渲染模式
- 点击：
  - `单次请求`
  - `顺序 20 次请求`
  - `清空结果`
- 页面会显示：
  - 实际 URL
  - 状态码
  - Content-Type
  - 字节数
  - 最近错误
  - 最近请求历史
  - 图片预览（当渲染模式为下载并解码）

## 目标用途

这个 App 的用途不是替代主 App，而是把问题缩到最小：

- 如果 **直连 j4** 闪退、代理不闪退，说明链路差异很关键
- 如果两边都不闪退，说明主 App 里的页面上下文仍然是重点怀疑对象
- 如果两边都闪退，则要继续排查图片加载/解码或系统兼容性问题

## 本地开发

```bash
brew install xcodegen
xcodegen generate
open ValuationPNGProbe.xcodeproj
```

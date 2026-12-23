# CI 修复循环交接（Session 5 结束时）

## 当前状态
- 最新 CI run: **51399171298**（round6 代码，concurrency guard 已加）排队中
- 本地 parse：125/125 全通过
- 远端 head: 0c63531（round6b + ci guard）

## 已收敛的错误轮次
| 轮次 | 错误数 | 修复内容 |
|---|---|---|
| run8 | 4669 | mangled 简写、Codable、重复声明 |
| run13 | 7379 | in-file 重复、嵌套类型、API 误用 |
| run16 | 4729 | Timing/Separator/PrintedCode 等 12 类型 |
| run20 | 4303 | 模块内嵌套限定、Codes 枚举、Self. 静态调用 |
| round6b | ? | Codes.find(in:) 关键字修复（未跑完） |

## 下一步（发送"继续"后）
1. `curl -s -H "Authorization: token <TOKEN>" https://api.github.com/repos/heicfast/FileFlorist-reconstructed/actions/runs?per_page=1` 查 run 51399171298 状态
2. 失败则从 artifacts 下载 build.log（artifact id 从 /artifacts API 取）
3. 错误分类 → 修复 → 提交推送（**务必用 `git add -- Sources/` 后核对 `git diff --cached --stat`，再 commit；防 index 陷阱**）
4. 重复直到 `swift build` 绿灯 → artifact 里会有 FileFlorist-rebuilt app bundle

## 已知未修完的错误类别（run20 残留 4303 个）
- `nil` requires contextual type (63) — 泛型上下文不明
- `cannot call value of non-function type '[String]'` (42) — 声明/调用不匹配
- optional unwrap (40) — String? 强解包缺失
- `cannot infer key path type` (40) — keypath 上下文

## 关键坑（勿再踩）
1. git stat-cache 陷阱：修改后 `git add` 可能不生效，用 `git hash-object` 对比 `git ls-files -s` 验证
2. GitHub 会对含 token 的文件 push 拦截——永远不 add upload/ 目录
3. 同模块嵌套类型引用不要带模块前缀
4. macOS CI runner 排队长且会 cancelled 旧 run——用 concurrency group

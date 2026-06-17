# AI 爆款主题生成器 — 产品设计文档

**日期**: 2026-06-17
**状态**: 设计定稿
**作者**: Claude (Brainstorming 流程)

---

## 1. 产品概述

一个真实可用的 AI 文案网页应用。用户选择平台后，AI（DeepSeek）每次生成 10 个不同风格的爆款视频主题。每个结果包含标题文案、风格标签、点击欲评分和推荐理由。支持复制、收藏、查看历史。

**核心价值**: 帮助内容创作者快速获取灵感，一键获得批量、多样化的爆款选题。

---

## 2. 技术架构

### 2.1 总体架构

```
Browser (React SPA)
  ↓ fetch (不暴露 API Key)
Express Server
  ├── /api/* — 业务接口
  ├── better-sqlite3 — 持久化
  └── DeepSeek API — AI 生成
```

### 2.2 技术选型

| 层 | 技术 | 理由 |
|---|---|---|
| 前端框架 | React 18 + TypeScript | 生态成熟，组件丰富 |
| 构建工具 | Vite | 开发热更新快，构建轻量 |
| UI 组件 | shadcn/ui | 现代设计，Tailwind 原生，高度可定制 |
| 样式 | Tailwind CSS | 响应式快，深色模式原生支持 |
| 后端 | Express.js + TypeScript | 轻量、稳定、生态最大 |
| 数据库 | better-sqlite3 | 零配置、单文件、高性能 |
| AI | DeepSeek API (chat/completions) | 中文强、价格极低 |

### 2.3 项目结构

```
ai-viral-topic-generator/
├── client/                    # 前端 (Vite + React)
│   ├── src/
│   │   ├── App.tsx
│   │   ├── components/
│   │   │   ├── PlatformSelector.tsx   # 平台选择
│   │   │   ├── TopicInput.tsx         # 主题输入
│   │   │   ├── GenerateButton.tsx     # 生成按钮
│   │   │   ├── TopicCard.tsx          # 结果卡片
│   │   │   ├── TopicGrid.tsx          # 结果网格
│   │   │   ├── HistoryPanel.tsx       # 历史侧栏
│   │   │   ├── FavoritesPanel.tsx     # 收藏面板
│   │   │   ├── EmptyState.tsx         # 空状态
│   │   │   ├── ErrorBanner.tsx        # 错误提示
│   │   │   └── ApiKeyWarning.tsx      # 无 API Key 警告
│   │   ├── hooks/
│   │   │   ├── useGenerate.ts         # 生成逻辑
│   │   │   ├── useFavorites.ts        # 收藏操作
│   │   │   └── useHistory.ts          # 历史记录
│   │   ├── types.ts                   # 类型定义
│   │   ├── api.ts                     # API 调用封装
│   │   └── config.ts                  # 配置
│   ├── index.html
│   ├── vite.config.ts
│   ├── tailwind.config.ts
│   └── package.json
│
├── server/                    # 后端 (Express)
│   ├── src/
│   │   ├── index.ts
│   │   ├── routes/
│   │   │   ├── generate.ts           # POST /api/generate
│   │   │   ├── favorites.ts          # CRUD 收藏
│   │   │   └── history.ts            # 查询历史
│   │   ├── services/
│   │   │   └── deepseek.ts           # DeepSeek API 调用 + prompt 构造
│   │   ├── db.ts                     # SQLite 初始化
│   │   ├── types.ts                  # 共享类型
│   │   └── config.ts                 # 环境变量
│   ├── tsconfig.json
│   └── package.json
│
├── package.json               # 根 workspace (可选)
└── .env                        # DEEPSEEK_API_KEY
```

---

## 3. 数据模型

### 3.1 数据库 (SQLite)

```sql
CREATE TABLE favorites (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  platform TEXT NOT NULL,
  title TEXT NOT NULL,
  style_tag TEXT NOT NULL,
  score INTEGER NOT NULL CHECK(score >= 1 AND score <= 10),
  reason TEXT NOT NULL,
  prompt TEXT NOT NULL DEFAULT '',
  created_at TEXT DEFAULT (datetime('now'))
);

CREATE TABLE generations (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  platform TEXT NOT NULL,
  prompt TEXT DEFAULT '',
  results TEXT NOT NULL,     -- JSON: TopicResult[]
  created_at TEXT DEFAULT (datetime('now'))
);

CREATE INDEX idx_favorites_created ON favorites(created_at DESC);
CREATE INDEX idx_generations_created ON generations(created_at DESC);
```

### 3.2 前端类型

```typescript
type Platform = 'douyin' | 'xiaohongshu' | 'kuaishou' | 'bilibili';

interface TopicResult {
  title: string;
  styleTag: string;   // 10 种预定义风格之一
  score: number;      // 1-10
  reason: string;
}

interface GenerateRequest {
  platform: Platform;
  prompt?: string;    // 用户输入的主题方向（可选）
}

interface GenerateResponse {
  topics: TopicResult[];
  generationId: number;
}

interface FavoriteItem {
  id: number;
  platform: Platform;
  title: string;
  styleTag: string;
  score: number;
  reason: string;
  prompt: string;
  createdAt: string;
}

interface HistoryItem {
  id: number;
  platform: Platform;
  prompt: string;
  results: TopicResult[];
  createdAt: string;
}
```

---

## 4. API 设计

| 方法 | 路径 | 描述 |
|---|---|---|
| POST | `/api/generate` | 生成 10 个主题 |
| POST | `/api/favorites` | 添加收藏 |
| GET | `/api/favorites` | 获取全部收藏 |
| DELETE | `/api/favorites/:id` | 取消收藏 |
| GET | `/api/history` | 获取历史列表（分页） |
| GET | `/api/history/:id` | 查看某次生成的完整结果 |
| GET | `/api/config` | 获取 DeepSeek API Key 配置状态 |

### POST /api/generate

**请求**:
```json
{ "platform": "douyin", "prompt": "副业赚钱" }
```

**响应**:
```json
{
  "topics": [
    {
      "title": "月薪3000到3万，我只做了这一件事",
      "style_tag": "悬念式",
      "score": 9,
      "reason": "用\"巨大反差\"制造好奇，让观众产生必须知道答案的心理"
    }
  ],
  "generationId": 42
}
```

### GET /api/config

**响应**:
```json
{ "hasApiKey": true }
```

用于前端判断是否显示 API Key 缺失警告。后端只返回布尔值，不暴露 key 本身。

### 错误处理

所有接口统一错误格式:
```json
{ "error": "描述性错误消息" }
```

HTTP 状态码:
- `200` — 成功
- `400` — 参数错误
- `500` — 服务器错误（含 DeepSeek API 调用失败）

---

## 5. Prompt 工程

### 系统提示词

```
你是一个爆款短视频主题策划专家。请为{platform}平台生成10个爆款视频主题。

要求：
- 每个主题包含：标题文案、风格标签(style_tag)、点击欲评分(score)、推荐理由(reason)
- 10个主题必须覆盖不同的风格
- 风格标签从以下列表中选用：悬念式、痛点式、反差式、热点借势、情感共鸣、数据震撼、干货前置、挑战互动、人设代入、反直觉
- 标题要符合{platform}平台的内容调性和用户偏好
- 评分1-10，要有区分度，避免全是高分
- {userTopic ? 围绕指定主题 : 覆盖当前热门方向}
- 风格标签只从列表中选择

严格按JSON格式返回，不包含其他文字：
{"topics": [{"title": "...", "style_tag": "...", "score": 7, "reason": "..."}]}
```

### 平台调性差异化

Prompt 中通过平台名称传递调性差异，不做额外的提示词分支。各平台关键词隐含在名称中：
- **抖音**: 快节奏、热门音乐、剧情反转
- **小红书**: 生活方式、种草、实用教程
- **快手**: 真实接地气、老铁文化、才艺展示
- **b站**: 深度内容、二次元、硬核知识

---

## 6. UI 设计

### 6.1 设计语言

- **色系**: 深色模式为主 (`#0a0a0a` 底色)
- **质感**: 毛玻璃卡片 (`backdrop-blur-xl`, 半透明边框)
- **动效**: 生成结果逐条 fade-in；悬停卡片轻微上浮
- **字体**: 系统无衬线字体栈 (Inter / -apple-system)

### 6.2 布局 (桌面 → 手机)

**桌面 (>768px)**: 两栏布局
- 左侧面板 (≈320px): 平台选择器 + 主题输入框 + 生成按钮 + 历史/收藏入口
- 右侧主区域: 结果网格 (2列 × 5行)

**手机 (<768px)**: 单栏上下布局
- 顶部: 平台选择器（横向滑动）
- 中段: 输入框 + 生成按钮
- 下方: 结果网格 (1列，瀑布流)

### 6.3 状态覆盖

| 状态 | 处理 |
|---|---|
| **加载中** | 生成按钮显示 spinner，禁用；10个 skeleton 卡片（脉冲动画） |
| **空状态** | 首次打开时显示引导文案 + 示例（"选择一个平台，点击生成"） |
| **成功** | 卡片逐条淡入 (stagger 动画, 间隔 80ms) |
| **错误** | 卡片区域显示错误提示 + 重试按钮，保留上次结果（如有） |
| **无 API Key** | 黄色横幅警示，生成按钮禁用，设置入口 |
| **收藏已存在** | ❤ 按钮空心/实心切换，toast 提示 "已收藏/已取消" |
| **复制成功** | toast 提示 "已复制到剪贴板" |
| **网络超时** | 显示 "请求超时，请检查网络后重试" |

### 6.4 组件树

```
App
├── Header (标题 + 设置入口)
├── MainLayout (响应式容器)
│   ├── Sidebar
│   │   ├── PlatformSelector
│   │   │   └── PlatformButton × 4
│   │   ├── TopicInput (可选输入框)
│   │   ├── GenerateButton
│   │   └── NavLinks (历史、收藏)
│   └── Content
│       ├── ApiKeyWarning (条件渲染)
│       ├── EmptyState / ErrorBanner (条件渲染)
│       └── TopicGrid
│           └── TopicCard × 10
│               ├── 主题文案
│               ├── 风格标签 (badge)
│               ├── 评分 (star + number)
│               ├── 推荐理由
│               └── 操作栏 (复制、收藏)
├── HistoryPanel (侧栏/抽屉)
│   └── HistoryItem × N
└── FavoritesPanel (侧栏/抽屉)
    └── FavoriteItem × N
```

---

## 7. 数据流

### 生成流程

```
用户点击生成
  → frontend: POST /api/generate { platform, prompt? }
  → server: 构造 prompt → 调 DeepSeek API
  → server: parse JSON 响应 → 校验格式
  → server: 保存到 generations 表
  → server: 返回 { topics, generationId }
  → frontend: 更新 TopicGrid 状态
  → frontend: 逐条动画渲染 10 张 TopicCard
```

### 收藏流程

```
用户点击 ❤ 收藏
  → frontend: POST /api/favorites { platform, title, style_tag, score, reason, prompt }
  → server: INSERT INTO favorites
  → server: 返回 { id }
  → frontend: 本地记录该卡片已收藏（实心 ❤）
  → frontend: toast "已收藏"

用户再次点击 ❤ 取消
  → frontend: DELETE /api/favorites/:id
  → server: DELETE FROM favorites
  → frontend: 本地标记未收藏（空心 🖤）
  → frontend: toast "已取消收藏"
```

---

## 8. 错误处理策略

| 场景 | 前端行为 | 后端行为 |
|---|---|---|
| 无 API Key | 黄色横幅 + 按钮禁用 | GET /config 返回 hasApiKey: false |
| DeepSeek API 超时 | 显示超时提示 + 重试按钮 | 30s 超时，返回 500 |
| JSON 解析失败 | 显示 "AI 响应格式异常" + 重试 | 捕获 parse 错误，返回友好消息 |
| 平台未选择 | 按钮禁用，tooltip "请先选择平台" | — |
| 数据库写入失败 | toast "保存失败，请重试" | 返回 500 |
| 网络断开 | 全局 error boundary 捕获 | — |

---

## 9. 非功能性需求

- **启动**: 单命令启动前后端（`concurrently` 或 npm workspace 脚本）
- **响应速度**: DeepSeek API 调用预期 3-8 秒，前端使用骨架屏预渲染
- **数据安全**: API Key 仅存服务端 `.env`，不传递到前端
- **兼容性**: 支持 Chrome/Firefox/Safari 最新两个大版本
- **包体积**: 控制在 200KB JS (gzip) 以内

---

## 10. 范围与排除

### 包含
- ✅ 10 个主题生成（核心功能）
- ✅ 按平台差异化输出
- ✅ 收藏/取消收藏
- ✅ 生成历史记录
- ✅ 复制单条主题
- ✅ 无 API Key 提示
- ✅ 响应式（桌面 + 手机）
- ✅ 深色模式

### 不包含（后续迭代）
- ❌ 用户登录/多用户
- ❌ 导出为图片/PDF
- ❌ 主题批量导出
- ❌ AI 生成主题二次编辑
- ❌ 数据分析/热门趋势
- ❌ 云端同步
- ❌ PWA / 离线支持

---

## 11. 开发路线图

1. **Phase 1 — 骨架**: 项目初始化、Express 服务器、SQLite、Vite + React 模板、基础 UI 布局
2. **Phase 2 — 核心生成**: DeepSeek 集成、Prompt 工程、结果展示卡片、动画
3. **Phase 3 — 辅助功能**: 收藏、历史、复制、错误处理、API Key 检测
4. **Phase 4 — 打磨**: 响应式适配、空状态、loading 态、toast、深色模式细节

# AI 爆款主题生成器 — 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 构建一个前后端分离的 AI 文案网页应用，用户选择平台后生成 10 个爆款视频主题，支持收藏、历史、复制。

**Architecture:** 前端 Vite + React + shadcn/ui 单页应用，后端 Express.js 代理 DeepSeek API 调用，SQLite 持久化收藏和历史记录。API Key 仅存服务端 `.env`。

**Tech Stack:** React 18 + TypeScript + Vite + Tailwind CSS + shadcn/ui | Express.js + better-sqlite3 | DeepSeek API (chat/completions)

---

## 文件结构

```
ai-viral-topic-generator/
├── package.json                     # Root: concurrently 启动前后端
├── .env                             # DEEPSEEK_API_KEY
│
├── server/
│   ├── package.json
│   ├── tsconfig.json
│   └── src/
│       ├── index.ts                 # Express 入口，挂载路由
│       ├── config.ts                # 环境变量加载
│       ├── db.ts                    # SQLite 初始化 + 建表
│       ├── types.ts                 # 共享类型
│       ├── routes/
│       │   ├── config.ts            # GET /api/config
│       │   ├── generate.ts          # POST /api/generate
│       │   ├── favorites.ts         # POST/GET/DELETE /api/favorites
│       │   └── history.ts           # GET /api/history
│       └── services/
│           └── deepseek.ts          # DeepSeek API 调用 + prompt 构造
│
├── client/
│   ├── package.json
│   ├── vite.config.ts
│   ├── tailwind.config.ts
│   ├── postcss.config.js
│   ├── tsconfig.json
│   ├── tsconfig.node.json
│   ├── index.html
│   ├── components.json              # shadcn/ui 配置
│   └── src/
│       ├── main.tsx
│       ├── App.tsx
│       ├── index.css
│       ├── types.ts
│       ├── api.ts
│       ├── config.ts
│       ├── hooks/
│       │   ├── useGenerate.ts
│       │   ├── useFavorites.ts
│       │   └── useHistory.ts
│       ├── lib/
│       │   └── utils.ts             # shadcn/ui 辅助函数
│       └── components/
│           ├── ui/                  # shadcn/ui 生成的组件
│           │   ├── button.tsx
│           │   ├── card.tsx
│           │   ├── badge.tsx
│           │   ├── toast.tsx
│           │   ├── toaster.tsx
│           │   ├── skeleton.tsx
│           │   └── sheet.tsx
│           ├── TopBar.tsx
│           ├── Sidebar.tsx
│           ├── PlatformSelector.tsx
│           ├── TopicInput.tsx
│           ├── GenerateButton.tsx
│           ├── TopicCard.tsx
│           ├── TopicGrid.tsx
│           ├── HistoryDrawer.tsx
│           ├── FavoritesDrawer.tsx
│           ├── EmptyState.tsx
│           └── ApiKeyWarning.tsx
```

---

## Global Constraints

- DeepSeek API base URL: `https://api.deepseek.com/v1/chat/completions`
- 模型: `deepseek-chat`
- API Key 从 `.env` 读取，变量名 `DEEPSEEK_API_KEY`
- 数据库路径: `server/data/app.db`（自动创建目录）
- 前端端口 5173，后端端口 3001
- 后端代理所有 `/api/*` 请求
- 所有 UI 文本使用中文
- 深色模式为主，默认启用

---

## 任务分解

### Task 1: 项目初始化和根配置

**Files:**
- Create: `package.json`
- Create: `.env`
- Create: `.gitignore`

**Interfaces:**
- Produces: 根 `package.json` 包含 `concurrently` 脚本启动前后端

- [ ] **Step 1: 创建根 package.json**

```json
{
  "name": "ai-viral-topic-generator",
  "private": true,
  "scripts": {
    "dev": "concurrently -n server,client -c blue,green \"npm run dev --prefix server\" \"npm run dev --prefix client\"",
    "build": "npm run build --prefix client && npm run build --prefix server"
  },
  "devDependencies": {
    "concurrently": "^9.0.0"
  }
}
```

- [ ] **Step 2: 创建 .env**

```
DEEPSEEK_API_KEY=your_deepseek_api_key_here
```

- [ ] **Step 3: 创建 .gitignore**

```
node_modules/
.env
server/data/
dist/
```

- [ ] **Step 4: 安装根依赖**

```bash
cd /Users/wx/ai/ai-viral-topic-generator
npm install
```

---

### Task 2: 后端项目初始化

**Files:**
- Create: `server/package.json`
- Create: `server/tsconfig.json`
- Create: `server/src/config.ts`
- Create: `server/src/types.ts`

**Interfaces:**
- Produces: `config.ts` 导出 `deepseekApiKey: string | null`、`port: number`
- Produces: `types.ts` 导出的类型供后续路由使用

- [ ] **Step 1: 创建 server/package.json**

```json
{
  "name": "server",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "tsx watch src/index.ts",
    "build": "tsc",
    "start": "node dist/index.js"
  },
  "dependencies": {
    "express": "^4.21.0",
    "cors": "^2.8.5",
    "better-sqlite3": "^11.0.0",
    "dotenv": "^16.4.0"
  },
  "devDependencies": {
    "tsx": "^4.19.0",
    "typescript": "^5.6.0",
    "@types/express": "^5.0.0",
    "@types/cors": "^2.8.17",
    "@types/better-sqlite3": "^7.6.0",
    "@types/node": "^22.0.0"
  }
}
```

- [ ] **Step 2: 创建 server/tsconfig.json**

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ES2022",
    "moduleResolution": "bundler",
    "outDir": "dist",
    "rootDir": "src",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "declaration": true
  },
  "include": ["src"]
}
```

- [ ] **Step 3: 创建 server/src/config.ts**

```typescript
import 'dotenv/config';
import { resolve, dirname } from 'path';
import { fileURLToPath } from 'url';

const __dirname = dirname(fileURLToPath(import.meta.url));

export const config = {
  deepseekApiKey: process.env.DEEPSEEK_API_KEY || null,
  port: parseInt(process.env.PORT || '3001', 10),
  dbPath: resolve(__dirname, '../data/app.db'),
};
```

- [ ] **Step 4: 创建 server/src/types.ts**

```typescript
export type Platform = 'douyin' | 'xiaohongshu' | 'kuaishou' | 'bilibili';

export interface TopicResult {
  title: string;
  style_tag: string;
  score: number;
  reason: string;
}

export interface GenerateRequest {
  platform: Platform;
  prompt?: string;
}

export interface GenerateResponse {
  topics: TopicResult[];
  generationId: number;
}

export interface FavoriteRow {
  id: number;
  platform: Platform;
  title: string;
  style_tag: string;
  score: number;
  reason: string;
  prompt: string;
  created_at: string;
}

export interface HistoryRow {
  id: number;
  platform: Platform;
  prompt: string;
  results: string;  // JSON string
  created_at: string;
}
```

- [ ] **Step 5: 安装后端依赖**

```bash
cd /Users/wx/ai/ai-viral-topic-generator/server
npm install
```

---

### Task 3: 后端数据库初始化

**Files:**
- Create: `server/src/db.ts`

**Interfaces:**
- Produces: `getDb()` 返回 Database 实例，确保表已创建

- [ ] **Step 1: 创建 server/src/db.ts**

```typescript
import Database from 'better-sqlite3';
import { mkdirSync, existsSync } from 'fs';
import { dirname } from 'path';
import { config } from './config.js';

let db: Database.Database | null = null;

export function getDb(): Database.Database {
  if (db) return db;

  const dir = dirname(config.dbPath);
  if (!existsSync(dir)) {
    mkdirSync(dir, { recursive: true });
  }

  db = new Database(config.dbPath);
  db.pragma('journal_mode = WAL');
  db.pragma('foreign_keys = ON');

  db.exec(`
    CREATE TABLE IF NOT EXISTS favorites (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      platform TEXT NOT NULL,
      title TEXT NOT NULL,
      style_tag TEXT NOT NULL,
      score INTEGER NOT NULL CHECK(score >= 1 AND score <= 10),
      reason TEXT NOT NULL,
      prompt TEXT NOT NULL DEFAULT '',
      created_at TEXT DEFAULT (datetime('now'))
    );

    CREATE TABLE IF NOT EXISTS generations (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      platform TEXT NOT NULL,
      prompt TEXT DEFAULT '',
      results TEXT NOT NULL,
      created_at TEXT DEFAULT (datetime('now'))
    );

    CREATE INDEX IF NOT EXISTS idx_favorites_created ON favorites(created_at DESC);
    CREATE INDEX IF NOT EXISTS idx_generations_created ON generations(created_at DESC);
  `);

  return db;
}
```

---

### Task 4: 后端 DeepSeek 服务

**Files:**
- Create: `server/src/services/deepseek.ts`

**Interfaces:**
- Produces: `generateTopics(platform: Platform, prompt?: string): Promise<TopicResult[]>`
- Consumes: `config.deepseekApiKey`、`TopicResult`、`Platform`

- [ ] **Step 1: 创建 server/src/services/deepseek.ts**

```typescript
import { config } from '../config.js';
import type { Platform, TopicResult } from '../types.js';

const DEEPSEEK_URL = 'https://api.deepseek.com/v1/chat/completions';

const PLATFORM_LABELS: Record<Platform, string> = {
  douyin: '抖音',
  xiaohongshu: '小红书',
  kuaishou: '快手',
  bilibili: '哔哩哔哩',
};

const STYLE_TAGS = [
  '悬念式', '痛点式', '反差式', '热点借势',
  '情感共鸣', '数据震撼', '干货前置', '挑战互动',
  '人设代入', '反直觉',
];

function buildPrompt(platform: Platform, userTopic?: string): string {
  const label = PLATFORM_LABELS[platform];
  const topicInstruction = userTopic
    ? `所有主题围绕"${userTopic}"这个方向展开`
    : '主题要覆盖当前热门方向，方向不限';

  return `你是一个爆款短视频主题策划专家。请为${label}平台生成10个爆款视频主题。

要求：
- 每个主题包含：标题文案(title)、风格标签(style_tag)、点击欲评分(score)、推荐理由(reason)
- 10个主题必须覆盖不同的风格
- 风格标签从以下列表中选用：${STYLE_TAGS.join('、')}
- 标题要符合${label}平台的内容调性和用户偏好
- 评分1-10，要有区分度，避免全是高分
- ${topicInstruction}
- 风格标签只从列表中选择，不要自创新词

请严格按以下JSON格式返回，不要包含其他文字：
{"topics": [{"title": "...", "style_tag": "...", "score": 7, "reason": "..."}]}`;
}

export async function generateTopics(
  platform: Platform,
  userPrompt?: string
): Promise<TopicResult[]> {
  if (!config.deepseekApiKey) {
    throw new Error('DEEPSEEK_API_KEY 未配置');
  }

  const response = await fetch(DEEPSEEK_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${config.deepseekApiKey}`,
    },
    body: JSON.stringify({
      model: 'deepseek-chat',
      messages: [
        { role: 'system', content: '你是一个专业的爆款短视频内容策划专家。请严格按照JSON格式输出。' },
        { role: 'user', content: buildPrompt(platform, userPrompt) },
      ],
      temperature: 1.0,
      max_tokens: 4096,
    }),
    signal: AbortSignal.timeout(30000),
  });

  if (!response.ok) {
    const errText = await response.text().catch(() => '');
    throw new Error(`DeepSeek API 错误 (${response.status}): ${errText}`);
  }

  const data = await response.json() as {
    choices: Array<{ message: { content: string } }>;
  };

  const content = data.choices?.[0]?.message?.content;
  if (!content) {
    throw new Error('DeepSeek 返回内容为空');
  }

  // Extract JSON from response (handle potential markdown fences)
  const jsonStr = content.replace(/```json\s*/g, '').replace(/```\s*/g, '').trim();
  const parsed = JSON.parse(jsonStr);

  if (!parsed.topics || !Array.isArray(parsed.topics) || parsed.topics.length !== 10) {
    throw new Error('AI 响应格式异常：主题数量不为10');
  }

  // Validate each topic
  for (const t of parsed.topics) {
    if (!t.title || !t.style_tag || typeof t.score !== 'number' || !t.reason) {
      throw new Error('AI 响应格式异常：主题字段不完整');
    }
  }

  return parsed.topics as TopicResult[];
}
```

---

### Task 5: 后端 API 路由

**Files:**
- Create: `server/src/routes/config.ts`
- Create: `server/src/routes/generate.ts`
- Create: `server/src/routes/favorites.ts`
- Create: `server/src/routes/history.ts`
- Create: `server/src/index.ts`

**Interfaces:**
- Produces: 完整的 Express 服务器，挂载所有路由
- Consumes: `getDb()`、`generateTopics()`、`config`

- [ ] **Step 1: 创建 server/src/routes/config.ts**

```typescript
import { Router } from 'express';
import { config } from '../config.js';

const router = Router();

router.get('/config', (_req, res) => {
  res.json({ hasApiKey: config.deepseekApiKey !== null });
});

export default router;
```

- [ ] **Step 2: 创建 server/src/routes/generate.ts**

```typescript
import { Router } from 'express';
import { generateTopics } from '../services/deepseek.js';
import { getDb } from '../db.js';

const router = Router();

router.post('/generate', async (req, res) => {
  try {
    const { platform, prompt } = req.body;

    if (!platform) {
      res.status(400).json({ error: '请选择平台' });
      return;
    }

    const validPlatforms = ['douyin', 'xiaohongshu', 'kuaishou', 'bilibili'];
    if (!validPlatforms.includes(platform)) {
      res.status(400).json({ error: '无效的平台选择' });
      return;
    }

    const topics = await generateTopics(platform, prompt);

    // Save to history
    const db = getDb();
    const stmt = db.prepare('INSERT INTO generations (platform, prompt, results) VALUES (?, ?, ?)');
    const result = stmt.run(platform, prompt || '', JSON.stringify(topics));

    res.json({ topics, generationId: result.lastInsertRowid });
  } catch (err) {
    const message = err instanceof Error ? err.message : '生成失败，请重试';
    console.error('Generate error:', err);
    res.status(500).json({ error: message });
  }
});

export default router;
```

- [ ] **Step 3: 创建 server/src/routes/favorites.ts**

```typescript
import { Router } from 'express';
import { getDb } from '../db.js';

const router = Router();

router.post('/favorites', (req, res) => {
  try {
    const { platform, title, style_tag, score, reason, prompt } = req.body;
    if (!platform || !title || !style_tag || !score || !reason) {
      res.status(400).json({ error: '缺少必要字段' });
      return;
    }

    const db = getDb();
    // Check if already favorited (same title + platform)
    const existing = db.prepare(
      'SELECT id FROM favorites WHERE platform = ? AND title = ?'
    ).get(platform, title) as { id: number } | undefined;

    if (existing) {
      res.json({ id: existing.id, alreadyExists: true });
      return;
    }

    const stmt = db.prepare(
      'INSERT INTO favorites (platform, title, style_tag, score, reason, prompt) VALUES (?, ?, ?, ?, ?, ?)'
    );
    const result = stmt.run(platform, title, style_tag, score, reason, prompt || '');
    res.json({ id: result.lastInsertRowid });
  } catch (err) {
    console.error('Add favorite error:', err);
    res.status(500).json({ error: '收藏失败，请重试' });
  }
});

router.get('/favorites', (_req, res) => {
  try {
    const db = getDb();
    const rows = db.prepare('SELECT * FROM favorites ORDER BY created_at DESC').all();
    res.json({ favorites: rows });
  } catch (err) {
    console.error('Get favorites error:', err);
    res.status(500).json({ error: '获取收藏失败' });
  }
});

router.delete('/favorites/:id', (req, res) => {
  try {
    const db = getDb();
    db.prepare('DELETE FROM favorites WHERE id = ?').run(req.params.id);
    res.json({ ok: true });
  } catch (err) {
    console.error('Delete favorite error:', err);
    res.status(500).json({ error: '取消收藏失败' });
  }
});

export default router;
```

- [ ] **Step 4: 创建 server/src/routes/history.ts**

```typescript
import { Router } from 'express';
import { getDb } from '../db.js';

const router = Router();

router.get('/history', (req, res) => {
  try {
    const page = Math.max(1, parseInt(req.query.page as string) || 1);
    const limit = Math.min(50, Math.max(1, parseInt(req.query.limit as string) || 20));
    const offset = (page - 1) * limit;

    const db = getDb();
    const total = (db.prepare('SELECT COUNT(*) as count FROM generations').get() as { count: number }).count;
    const rows = db.prepare(
      'SELECT * FROM generations ORDER BY created_at DESC LIMIT ? OFFSET ?'
    ).all(limit, offset);

    const history = (rows as Array<{
      id: number; platform: string; prompt: string; results: string; created_at: string;
    }>).map(row => ({
      ...row,
      results: JSON.parse(row.results),
    }));

    res.json({ history, total, page, limit });
  } catch (err) {
    console.error('Get history error:', err);
    res.status(500).json({ error: '获取历史记录失败' });
  }
});

router.get('/history/:id', (req, res) => {
  try {
    const db = getDb();
    const row = db.prepare('SELECT * FROM generations WHERE id = ?').get(req.params.id) as
      | { id: number; platform: string; prompt: string; results: string; created_at: string }
      | undefined;

    if (!row) {
      res.status(404).json({ error: '记录不存在' });
      return;
    }

    res.json({
      generation: {
        ...row,
        results: JSON.parse(row.results),
      },
    });
  } catch (err) {
    console.error('Get history detail error:', err);
    res.status(500).json({ error: '获取历史详情失败' });
  }
});

export default router;
```

- [ ] **Step 5: 创建 server/src/index.ts**

```typescript
import express from 'express';
import cors from 'cors';
import { config } from './config.js';
import configRouter from './routes/config.js';
import generateRouter from './routes/generate.js';
import favoritesRouter from './routes/favorites.js';
import historyRouter from './routes/history.js';

const app = express();
app.use(cors());
app.use(express.json());

app.use('/api', configRouter);
app.use('/api', generateRouter);
app.use('/api', favoritesRouter);
app.use('/api', historyRouter);

app.listen(config.port, () => {
  console.log(`✓ 后端运行在 http://localhost:${config.port}`);
});
```

- [ ] **Step 6: 验证后端可以启动**

```bash
cd /Users/wx/ai/ai-viral-topic-generator/server
npx tsx src/index.ts
# 预期输出: ✓ 后端运行在 http://localhost:3001
# Ctrl+C 停止
```

---

### Task 6: 前端项目初始化

**Files:**
- Create: `client/package.json`
- Create: `client/vite.config.ts`
- Create: `client/tailwind.config.ts`
- Create: `client/postcss.config.js`
- Create: `client/tsconfig.json`
- Create: `client/tsconfig.node.json`
- Create: `client/index.html`
- Create: `client/components.json`
- Create: `client/src/main.tsx`
- Create: `client/src/index.css`
- Create: `client/src/lib/utils.ts`

- [ ] **Step 1: 创建 client/package.json**

```json
{
  "name": "client",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc -b && vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "react": "^18.3.0",
    "react-dom": "^18.3.0",
    "lucide-react": "^0.460.0",
    "clsx": "^2.1.0",
    "tailwind-merge": "^2.5.0",
    "sonner": "^1.7.0"
  },
  "devDependencies": {
    "@types/react": "^18.3.0",
    "@types/react-dom": "^18.3.0",
    "@vitejs/plugin-react": "^4.3.0",
    "autoprefixer": "^10.4.0",
    "postcss": "^8.4.0",
    "tailwindcss": "^3.4.0",
    "typescript": "^5.6.0",
    "vite": "^6.0.0"
  }
}
```

- [ ] **Step 2: 创建 vite.config.ts**

```typescript
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import path from 'path';

export default defineConfig({
  plugins: [react()],
  resolve: {
    alias: {
      '@': path.resolve(__dirname, './src'),
    },
  },
  server: {
    port: 5173,
    proxy: {
      '/api': {
        target: 'http://localhost:3001',
        changeOrigin: true,
      },
    },
  },
});
```

- [ ] **Step 3: 创建 tailwind.config.ts**

```typescript
import type { Config } from 'tailwindcss';

export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  darkMode: 'class',
  theme: {
    extend: {
      colors: {
        surface: {
          DEFAULT: '#0a0a0a',
          card: 'rgba(255,255,255,0.04)',
          hover: 'rgba(255,255,255,0.08)',
        },
        border: 'rgba(255,255,255,0.1)',
      },
      fontFamily: {
        sans: ['Inter', '-apple-system', 'BlinkMacSystemFont', 'Segoe UI', 'sans-serif'],
      },
    },
  },
  plugins: [],
} satisfies Config;
```

- [ ] **Step 4: 创建 postcss.config.js**

```javascript
export default {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  },
};
```

- [ ] **Step 5: 创建 tsconfig.json**

```json
{
  "compilerOptions": {
    "target": "ES2020",
    "useDefineForClassFields": true,
    "lib": ["ES2020", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "skipLibCheck": true,
    "moduleResolution": "bundler",
    "allowImportingTsExtensions": true,
    "isolatedModules": true,
    "moduleDetection": "force",
    "noEmit": true,
    "jsx": "react-jsx",
    "strict": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "noFallthroughCasesInSwitch": true,
    "baseUrl": ".",
    "paths": {
      "@/*": ["./src/*"]
    }
  },
  "include": ["src"]
}
```

- [ ] **Step 6: 创建 tsconfig.node.json**

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "lib": ["ES2023"],
    "module": "ESNext",
    "skipLibCheck": true,
    "moduleResolution": "bundler",
    "allowImportingTsExtensions": true,
    "isolatedModules": true,
    "moduleDetection": "force",
    "noEmit": true,
    "strict": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "noFallthroughCasesInSwitch": true
  },
  "include": ["vite.config.ts"]
}
```

- [ ] **Step 7: 创建 index.html**

```html
<!DOCTYPE html>
<html lang="zh-CN" class="dark">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet" />
    <title>AI 爆款主题生成器</title>
  </head>
  <body class="bg-surface text-white antialiased">
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
```

- [ ] **Step 8: 创建 components.json (shadcn/ui)**

```json
{
  "$schema": "https://ui.shadcn.com/schema.json",
  "style": "default",
  "rsc": false,
  "tsx": true,
  "tailwind": {
    "config": "tailwind.config.ts",
    "css": "src/index.css",
    "baseColor": "slate",
    "cssVariables": false
  },
  "aliases": {
    "components": "@/components",
    "utils": "@/lib/utils"
  }
}
```

- [ ] **Step 9: 创建 src/main.tsx**

```tsx
import React from 'react';
import ReactDOM from 'react-dom/client';
import App from './App';
import './index.css';

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);
```

- [ ] **Step 10: 创建 src/index.css**

```css
@tailwind base;
@tailwind components;
@tailwind utilities;

html {
  color-scheme: dark;
}

body {
  min-height: 100vh;
}
```

- [ ] **Step 11: 创建 src/lib/utils.ts**

```typescript
import { type ClassValue, clsx } from 'clsx';
import { twMerge } from 'tailwind-merge';

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs));
}
```

- [ ] **Step 12: 安装前端依赖**

```bash
cd /Users/wx/ai/ai-viral-topic-generator/client
npm install
```

---

### Task 7: 前端类型和 API 层

**Files:**
- Create: `client/src/types.ts`
- Create: `client/src/api.ts`
- Create: `client/src/config.ts`

**Interfaces:**
- Produces: 类型定义和 API 调用函数供 hooks 和组件使用

- [ ] **Step 1: 创建 client/src/types.ts**

```typescript
export type Platform = 'douyin' | 'xiaohongshu' | 'kuaishou' | 'bilibili';

export const PLATFORM_LABELS: Record<Platform, string> = {
  douyin: '抖音',
  xiaohongshu: '小红书',
  kuaishou: '快手',
  bilibili: '哔哩哔哩',
};

export const PLATFORM_COLORS: Record<Platform, string> = {
  douyin: '#000000',
  xiaohongshu: '#fe2c55',
  kuaishou: '#ff6f00',
  bilibili: '#fb7299',
};

export interface TopicResult {
  title: string;
  style_tag: string;
  score: number;
  reason: string;
}

export interface GenerateResponse {
  topics: TopicResult[];
  generationId: number;
}

export interface FavoriteItem {
  id: number;
  platform: Platform;
  title: string;
  style_tag: string;
  score: number;
  reason: string;
  prompt: string;
  created_at: string;
}

export interface HistoryItem {
  id: number;
  platform: Platform;
  prompt: string;
  results: TopicResult[];
  created_at: string;
}
```

- [ ] **Step 2: 创建 client/src/api.ts**

```typescript
import type { Platform, TopicResult, FavoriteItem, HistoryItem } from './types';

export async function generateTopics(platform: Platform, prompt?: string): Promise<{
  topics: TopicResult[];
  generationId: number;
}> {
  const res = await fetch('/api/generate', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ platform, prompt }),
  });
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || '生成失败');
  return data;
}

export async function addFavorite(
  platform: Platform,
  title: string,
  style_tag: string,
  score: number,
  reason: string,
  prompt: string
): Promise<{ id: number }> {
  const res = await fetch('/api/favorites', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ platform, title, style_tag, score, reason, prompt }),
  });
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || '收藏失败');
  return data;
}

export async function getFavorites(): Promise<{ favorites: FavoriteItem[] }> {
  const res = await fetch('/api/favorites');
  return res.json();
}

export async function deleteFavorite(id: number): Promise<void> {
  const res = await fetch(`/api/favorites/${id}`, { method: 'DELETE' });
  if (!res.ok) throw new Error('取消收藏失败');
}

export async function getHistory(page = 1, limit = 20): Promise<{
  history: HistoryItem[];
  total: number;
  page: number;
  limit: number;
}> {
  const res = await fetch(`/api/history?page=${page}&limit=${limit}`);
  return res.json();
}

export async function getHistoryDetail(id: number): Promise<{ generation: HistoryItem }> {
  const res = await fetch(`/api/history/${id}`);
  return res.json();
}

export async function checkApiKey(): Promise<{ hasApiKey: boolean }> {
  const res = await fetch('/api/config');
  return res.json();
}
```

- [ ] **Step 3: 创建 client/src/config.ts**

```typescript
export const API_BASE = '/api';
```

---

### Task 8: 前端 shadcn/ui 组件安装

**Files:**
- Create: `client/src/components/ui/button.tsx`
- Create: `client/src/components/ui/card.tsx`
- Create: `client/src/components/ui/badge.tsx`
- Create: `client/src/components/ui/skeleton.tsx`
- Create: `client/src/components/ui/sheet.tsx`

这些是 shadcn/ui 的标准组件，手动创建以保持轻量化。

- [ ] **Step 1: 创建 button.tsx**

```tsx
import * as React from 'react';
import { cn } from '@/lib/utils';

export interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'default' | 'secondary' | 'outline' | 'ghost' | 'destructive';
  size?: 'default' | 'sm' | 'lg' | 'icon';
}

const Button = React.forwardRef<HTMLButtonElement, ButtonProps>(
  ({ className, variant = 'default', size = 'default', ...props }, ref) => {
    return (
      <button
        className={cn(
          'inline-flex items-center justify-center whitespace-nowrap rounded-lg text-sm font-medium transition-all duration-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white/20 disabled:pointer-events-none disabled:opacity-50',
          {
            'bg-white text-black hover:bg-white/90 active:scale-[0.97]': variant === 'default',
            'bg-white/10 text-white hover:bg-white/15': variant === 'secondary',
            'border border-white/20 bg-transparent hover:bg-white/5': variant === 'outline',
            'bg-transparent hover:bg-white/5': variant === 'ghost',
            'bg-red-500 text-white hover:bg-red-600': variant === 'destructive',
          },
          {
            'h-9 px-4 text-xs': size === 'sm',
            'h-10 px-5': size === 'default',
            'h-12 px-8 text-base': size === 'lg',
            'h-10 w-10': size === 'icon',
          },
          className,
        )}
        ref={ref}
        {...props}
      />
    );
  },
);
Button.displayName = 'Button';

export { Button };
```

- [ ] **Step 2: 创建 card.tsx**

```tsx
import * as React from 'react';
import { cn } from '@/lib/utils';

const Card = React.forwardRef<HTMLDivElement, React.HTMLAttributes<HTMLDivElement>>(
  ({ className, ...props }, ref) => (
    <div
      ref={ref}
      className={cn(
        'rounded-xl border border-white/10 bg-white/5 backdrop-blur-xl transition-all duration-200 hover:border-white/20',
        className,
      )}
      {...props}
    />
  ),
);
Card.displayName = 'Card';

const CardHeader = React.forwardRef<HTMLDivElement, React.HTMLAttributes<HTMLDivElement>>(
  ({ className, ...props }, ref) => (
    <div ref={ref} className={cn('flex flex-col space-y-1 p-5', className)} {...props} />
  ),
);
CardHeader.displayName = 'CardHeader';

const CardContent = React.forwardRef<HTMLDivElement, React.HTMLAttributes<HTMLDivElement>>(
  ({ className, ...props }, ref) => (
    <div ref={ref} className={cn('p-5 pt-0', className)} {...props} />
  ),
);
CardContent.displayName = 'CardContent';

export { Card, CardHeader, CardContent };
```

- [ ] **Step 3: 创建 badge.tsx**

```tsx
import * as React from 'react';
import { cn } from '@/lib/utils';

export interface BadgeProps extends React.HTMLAttributes<HTMLDivElement> {
  variant?: 'default' | 'secondary' | 'outline';
}

function Badge({ className, variant = 'default', ...props }: BadgeProps) {
  return (
    <div
      className={cn(
        'inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium',
        {
          'bg-white/10 text-white': variant === 'default',
          'bg-white/5 text-white/70': variant === 'secondary',
          'border border-white/20 text-white/70': variant === 'outline',
        },
        className,
      )}
      {...props}
    />
  );
}

export { Badge };
```

- [ ] **Step 4: 创建 skeleton.tsx**

```tsx
import { cn } from '@/lib/utils';

function Skeleton({ className, ...props }: React.HTMLAttributes<HTMLDivElement>) {
  return (
    <div
      className={cn('animate-pulse rounded-xl bg-white/5', className)}
      {...props}
    />
  );
}

export { Skeleton };
```

- [ ] **Step 5: 创建 sheet.tsx**

```tsx
import * as React from 'react';
import { cn } from '@/lib/utils';

interface SheetProps {
  open: boolean;
  onClose: () => void;
  children: React.ReactNode;
  side?: 'left' | 'right';
}

export function Sheet({ open, onClose, children, side = 'right' }: SheetProps) {
  React.useEffect(() => {
    if (open) {
      document.body.style.overflow = 'hidden';
    } else {
      document.body.style.overflow = '';
    }
    return () => { document.body.style.overflow = ''; };
  }, [open]);

  return (
    <>
      {/* Overlay */}
      <div
        className={cn(
          'fixed inset-0 z-40 bg-black/50 transition-opacity duration-200',
          open ? 'opacity-100' : 'pointer-events-none opacity-0',
        )}
        onClick={onClose}
      />
      {/* Panel */}
      <div
        className={cn(
          'fixed top-0 z-50 h-full w-full max-w-md bg-surface border-l border-white/10 shadow-2xl transition-transform duration-300',
          side === 'right' ? 'right-0' : 'left-0',
          open ? 'translate-x-0' : side === 'right' ? 'translate-x-full' : '-translate-x-full',
        )}
      >
        {children}
      </div>
    </>
  );
}
```

---

### Task 9: 前端核心组件 — 布局和侧栏

**Files:**
- Create: `client/src/components/TopBar.tsx`
- Create: `client/src/components/Sidebar.tsx`
- Create: `client/src/components/PlatformSelector.tsx`
- Create: `client/src/components/TopicInput.tsx`
- Create: `client/src/components/GenerateButton.tsx`
- Create: `client/src/App.tsx`

- [ ] **Step 1: 创建 TopBar.tsx**

```tsx
import { Sparkles } from 'lucide-react';

export default function TopBar() {
  return (
    <header className="flex items-center justify-between border-b border-white/10 px-6 py-4">
      <div className="flex items-center gap-2">
        <Sparkles className="h-5 w-5 text-yellow-400" />
        <h1 className="text-lg font-semibold">AI 爆款主题生成器</h1>
      </div>
    </header>
  );
}
```

- [ ] **Step 2: 创建 PlatformSelector.tsx**

```tsx
import type { Platform } from '@/types';
import { PLATFORM_LABELS } from '@/types';
import { cn } from '@/lib/utils';

interface Props {
  selected: Platform | null;
  onSelect: (p: Platform) => void;
}

const platforms: Platform[] = ['douyin', 'xiaohongshu', 'kuaishou', 'bilibili'];

export default function PlatformSelector({ selected, onSelect }: Props) {
  return (
    <div>
      <label className="text-sm text-white/60 mb-2 block">选择平台</label>
      <div className="grid grid-cols-2 gap-2">
        {platforms.map((p) => (
          <button
            key={p}
            onClick={() => onSelect(p)}
            className={cn(
              'rounded-lg px-4 py-3 text-sm font-medium transition-all duration-200 border',
              selected === p
                ? 'border-white bg-white/10 text-white'
                : 'border-white/10 bg-white/5 text-white/50 hover:border-white/20 hover:text-white/80',
            )}
          >
            {PLATFORM_LABELS[p]}
          </button>
        ))}
      </div>
    </div>
  );
}
```

- [ ] **Step 3: 创建 TopicInput.tsx**

```tsx
import { cn } from '@/lib/utils';

interface Props {
  value: string;
  onChange: (v: string) => void;
}

export default function TopicInput({ value, onChange }: Props) {
  return (
    <div>
      <label className="text-sm text-white/60 mb-2 block">输入主题方向（可选）</label>
      <input
        type="text"
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder="例如：副业赚钱、美妆教程、数码评测..."
        className={cn(
          'w-full rounded-lg border border-white/10 bg-white/5 px-4 py-3 text-sm text-white',
          'placeholder:text-white/30',
          'focus:border-white/30 focus:outline-none focus:ring-1 focus:ring-white/20',
          'transition-all duration-200',
        )}
      />
    </div>
  );
}
```

- [ ] **Step 4: 创建 GenerateButton.tsx**

```tsx
import { Loader2, Sparkles } from 'lucide-react';
import { Button } from '@/components/ui/button';

interface Props {
  onClick: () => void;
  loading: boolean;
  disabled: boolean;
}

export default function GenerateButton({ onClick, loading, disabled }: Props) {
  return (
    <Button
      onClick={onClick}
      disabled={disabled || loading}
      size="lg"
      className="w-full gap-2"
    >
      {loading ? (
        <Loader2 className="h-4 w-4 animate-spin" />
      ) : (
        <Sparkles className="h-4 w-4" />
      )}
      {loading ? 'AI 生成中...' : '✨ 生成爆款主题'}
    </Button>
  );
}
```

- [ ] **Step 5: 创建 Sidebar.tsx**

```tsx
import { History, Heart } from 'lucide-react';
import { Button } from '@/components/ui/button';
import PlatformSelector from './PlatformSelector';
import TopicInput from './TopicInput';
import GenerateButton from './GenerateButton';
import ApiKeyWarning from './ApiKeyWarning';
import type { Platform } from '@/types';

interface Props {
  platform: Platform | null;
  onPlatformSelect: (p: Platform) => void;
  topic: string;
  onTopicChange: (v: string) => void;
  onGenerate: () => void;
  loading: boolean;
  canGenerate: boolean;
  hasApiKey: boolean;
  onOpenHistory: () => void;
  onOpenFavorites: () => void;
}

export default function Sidebar({
  platform, onPlatformSelect, topic, onTopicChange,
  onGenerate, loading, canGenerate, hasApiKey,
  onOpenHistory, onOpenFavorites,
}: Props) {
  return (
    <aside className="flex w-full flex-col gap-6 lg:w-72 xl:w-80">
      {!hasApiKey && <ApiKeyWarning />}
      <PlatformSelector selected={platform} onSelect={onPlatformSelect} />
      <TopicInput value={topic} onChange={onTopicChange} />
      <GenerateButton
        onClick={onGenerate}
        loading={loading}
        disabled={!canGenerate}
      />
      <div className="flex gap-2">
        <Button variant="outline" size="sm" className="flex-1 gap-1.5" onClick={onOpenHistory}>
          <History className="h-3.5 w-3.5" /> 历史
        </Button>
        <Button variant="outline" size="sm" className="flex-1 gap-1.5" onClick={onOpenFavorites}>
          <Heart className="h-3.5 w-3.5" /> 收藏
        </Button>
      </div>
    </aside>
  );
}
```

- [ ] **Step 6: 创建 App.tsx**

```tsx
import { useEffect, useState, useCallback } from 'react';
import { Toaster, toast } from 'sonner';
import TopBar from './components/TopBar';
import Sidebar from './components/Sidebar';
import TopicGrid from './components/TopicGrid';
import HistoryDrawer from './components/HistoryDrawer';
import FavoritesDrawer from './components/FavoritesDrawer';
import { checkApiKey } from './api';
import type { Platform, TopicResult } from './types';

export default function App() {
  const [platform, setPlatform] = useState<Platform | null>(null);
  const [topic, setTopic] = useState('');
  const [loading, setLoading] = useState(false);
  const [results, setResults] = useState<TopicResult[] | null>(null);
  const [generationId, setGenerationId] = useState<number | null>(null);
  const [hasApiKey, setHasApiKey] = useState(true);
  const [historyOpen, setHistoryOpen] = useState(false);
  const [favoritesOpen, setFavoritesOpen] = useState(false);
  const [favoritedIds, setFavoritedIds] = useState<Set<string>>(new Set());
  const [currentPrompt, setCurrentPrompt] = useState('');

  useEffect(() => {
    checkApiKey().then((r) => setHasApiKey(r.hasApiKey)).catch(() => {});
  }, []);

  const handleGenerate = useCallback(async () => {
    if (!platform) return;
    setLoading(true);
    setCurrentPrompt(topic);
    try {
      const data = await import('./api').then((m) =>
        m.generateTopics(platform, topic || undefined)
      );
      setResults(data.topics);
      setGenerationId(data.generationId);
    } catch (err) {
      toast.error(err instanceof Error ? err.message : '生成失败');
    } finally {
      setLoading(false);
    }
  }, [platform, topic]);

  const canGenerate = platform !== null && !loading && hasApiKey;

  return (
    <div className="min-h-screen bg-surface text-white">
      <TopBar />
      <div className="mx-auto flex max-w-7xl flex-col gap-6 p-6 lg:flex-row">
        <Sidebar
          platform={platform}
          onPlatformSelect={setPlatform}
          topic={topic}
          onTopicChange={setTopic}
          onGenerate={handleGenerate}
          loading={loading}
          canGenerate={canGenerate}
          hasApiKey={hasApiKey}
          onOpenHistory={() => setHistoryOpen(true)}
          onOpenFavorites={() => setFavoritesOpen(true)}
        />
        <main className="flex-1">
          <TopicGrid
            results={results}
            loading={loading}
            platform={platform}
            prompt={currentPrompt}
            favoritedIds={favoritedIds}
            onFavoritedIdsChange={setFavoritedIds}
          />
        </main>
      </div>
      <HistoryDrawer open={historyOpen} onClose={() => setHistoryOpen(false)} />
      <FavoritesDrawer
        open={favoritesOpen}
        onClose={() => setFavoritesOpen(false)}
        favoritedIds={favoritedIds}
        onFavoritedIdsChange={setFavoritedIds}
      />
      <Toaster
        position="top-center"
        toastOptions={{
          style: { background: '#1a1a1a', color: '#fff', border: '1px solid rgba(255,255,255,0.1)' },
        }}
      />
    </div>
  );
}
```

---

### Task 10: 前端核心组件 — 结果展示

**Files:**
- Create: `client/src/components/TopicCard.tsx`
- Create: `client/src/components/TopicGrid.tsx`
- Create: `client/src/components/EmptyState.tsx`
- Create: `client/src/components/ApiKeyWarning.tsx`

- [ ] **Step 1: 创建 TopicCard.tsx**

```tsx
import { useState, useEffect } from 'react';
import { Copy, Heart, Star } from 'lucide-react';
import { Card, CardContent } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { cn } from '@/lib/utils';
import { addFavorite, deleteFavorite } from '@/api';
import { toast } from 'sonner';
import type { TopicResult, Platform } from '@/types';

const STYLE_COLORS: Record<string, string> = {
  '悬念式': 'bg-yellow-500/20 text-yellow-300 border-yellow-500/30',
  '痛点式': 'bg-red-500/20 text-red-300 border-red-500/30',
  '反差式': 'bg-purple-500/20 text-purple-300 border-purple-500/30',
  '热点借势': 'bg-blue-500/20 text-blue-300 border-blue-500/30',
  '情感共鸣': 'bg-pink-500/20 text-pink-300 border-pink-500/30',
  '数据震撼': 'bg-cyan-500/20 text-cyan-300 border-cyan-500/30',
  '干货前置': 'bg-emerald-500/20 text-emerald-300 border-emerald-500/30',
  '挑战互动': 'bg-orange-500/20 text-orange-300 border-orange-500/30',
  '人设代入': 'bg-indigo-500/20 text-indigo-300 border-indigo-500/30',
  '反直觉': 'bg-rose-500/20 text-rose-300 border-rose-500/30',
};

function getScoreColor(score: number): string {
  if (score >= 9) return 'text-red-400';
  if (score >= 7) return 'text-orange-400';
  if (score >= 5) return 'text-yellow-400';
  return 'text-gray-400';
}

interface Props {
  topic: TopicResult;
  index: number;
  platform: Platform;
  prompt: string;
  isFavorited: boolean;
  onFavoritedChange: (title: string, nowFavorited: boolean) => void;
}

export default function TopicCard({ topic, index, platform, prompt, isFavorited, onFavoritedChange }: Props) {
  const [visible, setVisible] = useState(false);
  const [favoriteLoading, setFavoriteLoading] = useState(false);

  useEffect(() => {
    const timer = setTimeout(() => setVisible(true), index * 80);
    return () => clearTimeout(timer);
  }, [index]);

  const handleCopy = () => {
    navigator.clipboard.writeText(topic.title).then(() => {
      toast.success('已复制到剪贴板');
    });
  };

  const handleFavorite = async () => {
    if (favoriteLoading) return;
    setFavoriteLoading(true);
    try {
      if (isFavorited) {
        // We need to find the ID — handled externally via the set
        toast.error('请从收藏面板取消');
      } else {
        await addFavorite(platform, topic.title, topic.style_tag, topic.score, topic.reason, prompt);
        onFavoritedChange(topic.title, true);
        toast.success('已收藏');
      }
    } catch (err) {
      toast.error(err instanceof Error ? err.message : '操作失败');
    } finally {
      setFavoriteLoading(false);
    }
  };

  return (
    <div
      className={cn(
        'transition-all duration-500',
        visible ? 'translate-y-0 opacity-100' : 'translate-y-4 opacity-0',
      )}
    >
      <Card className="group">
        <CardContent className="p-5">
          <div className="mb-3 flex items-start justify-between gap-3">
            <h3 className="text-base font-semibold leading-snug text-white">
              {topic.title}
            </h3>
            <div className="flex items-center gap-1 whitespace-nowrap text-sm font-medium">
              <Star className={cn('h-3.5 w-3.5 fill-current', getScoreColor(topic.score))} />
              <span className={getScoreColor(topic.score)}>{topic.score}/10</span>
            </div>
          </div>

          <div className="mb-3">
            <Badge
              className={cn(
                'border text-xs',
                STYLE_COLORS[topic.style_tag] || 'bg-white/10 text-white',
              )}
            >
              {topic.style_tag}
            </Badge>
          </div>

          <p className="text-sm leading-relaxed text-white/50">{topic.reason}</p>

          <div className="mt-4 flex gap-2 opacity-0 transition-opacity group-hover:opacity-100">
            <Button variant="ghost" size="sm" className="gap-1.5 text-xs" onClick={handleCopy}>
              <Copy className="h-3.5 w-3.5" /> 复制
            </Button>
            <Button
              variant="ghost"
              size="sm"
              className={cn('gap-1.5 text-xs', isFavorited && 'text-red-400')}
              onClick={handleFavorite}
              disabled={favoriteLoading}
            >
              <Heart className={cn('h-3.5 w-3.5', isFavorited && 'fill-current')} />
              {isFavorited ? '已收藏' : '收藏'}
            </Button>
          </div>

          {/* Mobile: always visible actions */}
          <div className="mt-4 flex gap-2 lg:hidden">
            <Button variant="ghost" size="sm" className="gap-1.5 text-xs" onClick={handleCopy}>
              <Copy className="h-3.5 w-3.5" /> 复制
            </Button>
            <Button
              variant="ghost"
              size="sm"
              className={cn('gap-1.5 text-xs', isFavorited && 'text-red-400')}
              onClick={handleFavorite}
              disabled={favoriteLoading}
            >
              <Heart className={cn('h-3.5 w-3.5', isFavorited && 'fill-current')} />
              {isFavorited ? '已收藏' : '收藏'}
            </Button>
          </div>
        </CardContent>
      </Card>
    </div>
  );
}
```

- [ ] **Step 2: 创建 TopicGrid.tsx**

```tsx
import { Skeleton } from '@/components/ui/skeleton';
import EmptyState from './EmptyState';
import TopicCard from './TopicCard';
import type { TopicResult, Platform } from '@/types';

interface Props {
  results: TopicResult[] | null;
  loading: boolean;
  platform: Platform | null;
  prompt: string;
  favoritedIds: Set<string>;
  onFavoritedIdsChange: (ids: Set<string>) => void;
}

export default function TopicGrid({ results, loading, platform, prompt, favoritedIds, onFavoritedIdsChange }: Props) {
  if (loading) {
    return (
      <div className="grid gap-4 sm:grid-cols-2">
        {Array.from({ length: 10 }).map((_, i) => (
          <Skeleton key={i} className="h-44 w-full" />
        ))}
      </div>
    );
  }

  if (!results) {
    return <EmptyState platform={platform} />;
  }

  return (
    <div className="grid gap-4 sm:grid-cols-2">
      {results.map((topic, i) => (
        <TopicCard
          key={i}
          topic={topic}
          index={i}
          platform={platform!}
          prompt={prompt}
          isFavorited={favoritedIds.has(topic.title)}
          onFavoritedChange={(title, now) => {
            const next = new Set(favoritedIds);
            if (now) next.add(title);
            else next.delete(title);
            onFavoritedIdsChange(next);
          }}
        />
      ))}
    </div>
  );
}
```

- [ ] **Step 3: 创建 EmptyState.tsx**

```tsx
import { Sparkles, MousePointerClick } from 'lucide-react';
import type { Platform } from '@/types';
import { PLATFORM_LABELS } from '@/types';

interface Props {
  platform: Platform | null;
}

export default function EmptyState({ platform }: Props) {
  return (
    <div className="flex flex-col items-center justify-center py-20">
      <div className="mb-6 rounded-full bg-white/5 p-4">
        <Sparkles className="h-8 w-8 text-yellow-400" />
      </div>
      <h2 className="mb-2 text-xl font-semibold text-white">
        {platform ? `准备就绪 · ${PLATFORM_LABELS[platform]}` : '选择一个平台开始'}
      </h2>
      <p className="mb-6 text-center text-sm text-white/40">
        {platform
          ? '点击「生成爆款主题」让 AI 为你创作 10 个爆款选题'
          : '先在左侧选择一个平台，然后点击生成按钮'}
      </p>
      {!platform && (
        <div className="flex items-center gap-1 text-xs text-white/30">
          <MousePointerClick className="h-3.5 w-3.5" />
          选择平台后即可生成
        </div>
      )}
    </div>
  );
}
```

- [ ] **Step 4: 创建 ApiKeyWarning.tsx**

```tsx
import { AlertTriangle } from 'lucide-react';

export default function ApiKeyWarning() {
  return (
    <div className="rounded-lg border border-yellow-500/30 bg-yellow-500/10 p-4">
      <div className="flex items-start gap-3">
        <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0 text-yellow-400" />
        <div className="min-w-0">
          <p className="text-sm font-medium text-yellow-300">未配置 API Key</p>
          <p className="mt-1 text-xs text-yellow-200/60">
            请在 <code className="rounded bg-white/10 px-1 py-0.5 text-yellow-300">server/.env</code> 中设置{' '}
            <code className="rounded bg-white/10 px-1 py-0.5 text-yellow-300">DEEPSEEK_API_KEY</code>
          </p>
        </div>
      </div>
    </div>
  );
}
```

---

### Task 11: 前端功能组件 — 历史和收藏面板

**Files:**
- Create: `client/src/components/HistoryDrawer.tsx`
- Create: `client/src/components/FavoritesDrawer.tsx`

- [ ] **Step 1: 创建 HistoryDrawer.tsx**

```tsx
import { useEffect, useState } from 'react';
import { X, Clock, ChevronRight } from 'lucide-react';
import { Sheet } from '@/components/ui/sheet';
import { Button } from '@/components/ui/button';
import { getHistory } from '@/api';
import { PLATFORM_LABELS } from '@/types';
import type { HistoryItem } from '@/types';

interface Props {
  open: boolean;
  onClose: () => void;
}

export default function HistoryDrawer({ open, onClose }: Props) {
  const [history, setHistory] = useState<HistoryItem[]>([]);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (open) {
      setLoading(true);
      getHistory(1, 50)
        .then((r) => setHistory(r.history))
        .catch(() => {})
        .finally(() => setLoading(false));
    }
  }, [open]);

  return (
    <Sheet open={open} onClose={onClose}>
      <div className="flex h-full flex-col">
        <div className="flex items-center justify-between border-b border-white/10 px-6 py-4">
          <div className="flex items-center gap-2">
            <Clock className="h-4 w-4 text-white/60" />
            <h2 className="text-sm font-semibold">生成历史</h2>
          </div>
          <Button variant="ghost" size="icon" onClick={onClose}>
            <X className="h-4 w-4" />
          </Button>
        </div>
        <div className="flex-1 overflow-y-auto p-4">
          {loading ? (
            <div className="space-y-3">
              {Array.from({ length: 5 }).map((_, i) => (
                <div key={i} className="animate-pulse rounded-lg bg-white/5 p-4">
                  <div className="mb-2 h-4 w-20 rounded bg-white/10" />
                  <div className="h-3 w-40 rounded bg-white/5" />
                </div>
              ))}
            </div>
          ) : history.length === 0 ? (
            <p className="py-10 text-center text-sm text-white/30">暂无生成历史</p>
          ) : (
            <div className="space-y-2">
              {history.map((item) => (
                <div
                  key={item.id}
                  className="cursor-pointer rounded-lg border border-white/10 bg-white/5 p-4 transition-colors hover:bg-white/10"
                  onClick={() => onClose()}
                >
                  <div className="mb-1 flex items-center gap-2">
                    <span className="rounded bg-white/10 px-1.5 py-0.5 text-xs text-white/60">
                      {PLATFORM_LABELS[item.platform]}
                    </span>
                    <span className="text-xs text-white/30">
                      {new Date(item.created_at + 'Z').toLocaleString('zh-CN')}
                    </span>
                  </div>
                  <p className="text-sm text-white/70 line-clamp-1">
                    {item.prompt || '(通用方向)'}
                  </p>
                  <div className="mt-2 flex items-center gap-1 text-xs text-white/40">
                    <span>{item.results.length} 个主题</span>
                    <ChevronRight className="h-3 w-3" />
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </Sheet>
  );
}
```

- [ ] **Step 2: 创建 FavoritesDrawer.tsx**

```tsx
import { useEffect, useState } from 'react';
import { X, Heart, Trash2 } from 'lucide-react';
import { Sheet } from '@/components/ui/sheet';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { getFavorites, deleteFavorite } from '@/api';
import { PLATFORM_LABELS } from '@/types';
import { toast } from 'sonner';
import type { FavoriteItem } from '@/types';
import { cn } from '@/lib/utils';

interface Props {
  open: boolean;
  onClose: () => void;
  favoritedIds: Set<string>;
  onFavoritedIdsChange: (ids: Set<string>) => void;
}

const STYLE_COLORS: Record<string, string> = {
  '悬念式': 'bg-yellow-500/20 text-yellow-300',
  '痛点式': 'bg-red-500/20 text-red-300',
  '反差式': 'bg-purple-500/20 text-purple-300',
  '热点借势': 'bg-blue-500/20 text-blue-300',
  '情感共鸣': 'bg-pink-500/20 text-pink-300',
  '数据震撼': 'bg-cyan-500/20 text-cyan-300',
  '干货前置': 'bg-emerald-500/20 text-emerald-300',
  '挑战互动': 'bg-orange-500/20 text-orange-300',
  '人设代入': 'bg-indigo-500/20 text-indigo-300',
  '反直觉': 'bg-rose-500/20 text-rose-300',
};

export default function FavoritesDrawer({ open, onClose, favoritedIds, onFavoritedIdsChange }: Props) {
  const [favorites, setFavorites] = useState<FavoriteItem[]>([]);
  const [loading, setLoading] = useState(false);

  const load = () => {
    setLoading(true);
    getFavorites()
      .then((r) => {
        setFavorites(r.favorites);
        onFavoritedIdsChange(new Set(r.favorites.map((f) => f.title)));
      })
      .catch(() => {})
      .finally(() => setLoading(false));
  };

  useEffect(() => {
    if (open) load();
  }, [open]);

  const handleDelete = async (id: number, title: string) => {
    try {
      await deleteFavorite(id);
      setFavorites((prev) => prev.filter((f) => f.id !== id));
      onFavoritedIdsChange(new Set([...favoritedIds].filter((t) => t !== title)));
      toast.success('已取消收藏');
    } catch {
      toast.error('取消收藏失败');
    }
  };

  return (
    <Sheet open={open} onClose={onClose}>
      <div className="flex h-full flex-col">
        <div className="flex items-center justify-between border-b border-white/10 px-6 py-4">
          <div className="flex items-center gap-2">
            <Heart className="h-4 w-4 text-red-400" />
            <h2 className="text-sm font-semibold">我的收藏</h2>
          </div>
          <Button variant="ghost" size="icon" onClick={onClose}>
            <X className="h-4 w-4" />
          </Button>
        </div>
        <div className="flex-1 overflow-y-auto p-4">
          {loading ? (
            <div className="space-y-3">
              {Array.from({ length: 3 }).map((_, i) => (
                <div key={i} className="animate-pulse rounded-lg bg-white/5 p-4">
                  <div className="mb-2 h-4 w-3/4 rounded bg-white/10" />
                  <div className="h-3 w-1/4 rounded bg-white/5" />
                </div>
              ))}
            </div>
          ) : favorites.length === 0 ? (
            <p className="py-10 text-center text-sm text-white/30">暂无收藏</p>
          ) : (
            <div className="space-y-3">
              {favorites.map((item) => (
                <div
                  key={item.id}
                  className="rounded-lg border border-white/10 bg-white/5 p-4"
                >
                  <div className="mb-1 flex items-center gap-2">
                    <span className="rounded bg-white/10 px-1.5 py-0.5 text-xs text-white/60">
                      {PLATFORM_LABELS[item.platform]}
                    </span>
                    <span className={cn(
                      'rounded px-1.5 py-0.5 text-xs',
                      STYLE_COLORS[item.style_tag] || 'bg-white/10 text-white/60'
                    )}>
                      {item.style_tag}
                    </span>
                  </div>
                  <p className="mb-2 text-sm font-medium text-white">{item.title}</p>
                  <p className="mb-3 text-xs text-white/40 line-clamp-2">{item.reason}</p>
                  <div className="flex items-center justify-between">
                    <span className="text-xs text-white/30">
                      {new Date(item.created_at + 'Z').toLocaleString('zh-CN')}
                    </span>
                    <Button
                      variant="ghost"
                      size="sm"
                      className="h-8 gap-1 text-xs text-red-400 hover:text-red-300"
                      onClick={() => handleDelete(item.id, item.title)}
                    >
                      <Trash2 className="h-3.5 w-3.5" /> 取消收藏
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </Sheet>
  );
}
```

---

### Task 12: 构建验证和启动

- [ ] **Step 1: 验证后端编译无错误**

```bash
cd /Users/wx/ai/ai-viral-topic-generator/server
npx tsc --noEmit
# 预期输出: 无错误
```

- [ ] **Step 2: 验证前端编译无错误**

```bash
cd /Users/wx/ai/ai-viral-topic-generator/client
npx tsc --noEmit
# 预期输出: 无错误
```

- [ ] **Step 3: 启动完整应用**

```bash
cd /Users/wx/ai/ai-viral-topic-generator
npm run dev
# 预期: 同时启动 server (3001) 和 client (5173)
```

- [ ] **Step 4: 浏览器打开验证**

打开 `http://localhost:5173`，确认页面加载、选择平台、点击生成（需要先设置 `.env` 中的 DEEPSEEK_API_KEY）

---

## 自检

**Spec 覆盖检查:**
- ✅ 10 个主题生成 → Task 4 (deepseek.ts) + Task 10 (TopicGrid/TopicCard)
- ✅ 按平台差异化 → Task 4 (buildPrompt 使用平台标签)
- ✅ 收藏/取消收藏 → Task 5 (favorites route) + Task 11 (FavoritesDrawer)
- ✅ 生成历史 → Task 5 (history route) + Task 11 (HistoryDrawer)
- ✅ 复制单条主题 → Task 10 (TopicCard handleCopy)
- ✅ 无 API Key 提示 → Task 4 (deepseek.ts 错误) + Task 10 (ApiKeyWarning)
- ✅ 响应式设计 → Task 9 (App layout flex + Sidebar lg:w) + Task 10 (TopicGrid sm:grid-cols-2)
- ✅ 深色模式 → Task 6 (index.html class="dark" + tailwind.config darkMode)

**占位符检查:** 无 TBD/TODO 残留，所有步骤含完整代码。

**类型一致性:**
- `Platform` 类型在 server 和 client 分别定义，值一致
- `TopicResult` 使用 `style_tag` (snake_case) 以匹配 DeepSeek JSON 输出
- API 返回字段与前端类型一致

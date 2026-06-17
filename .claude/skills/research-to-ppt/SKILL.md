---
name: research-to-ppt
description: "Use this skill when the user wants to research a topic online and generate a PowerPoint presentation from the research findings. Combines web search with the pptx skill to create research-backed, well-designed slide decks. Trigger when user mentions: 'research and create ppt', 'search and make slides', 'research to ppt', 'research-to-ppt', or any request to search the web and build a presentation from the results."
---

# research-to-ppt Skill

Researches a topic via web search, organizes findings into a structured slide outline, then generates a polished PowerPoint presentation using the **pptx** skill.

---

## Workflow Overview

```
User Topic → Web Research → Outline → PPT Generation → QA
```

---

## Phase 1: Research

**Goal**: Gather comprehensive, up-to-date information on the topic.

1. **Broad search** — Use `WebSearch` to find general information on the topic.
   - Search in Chinese if the user's topic is in Chinese; English otherwise.
   - Aim for 3–5 diverse search queries to cover different angles (overview, latest trends, key facts, statistics, case studies).

2. **Deep read** — Use `WebFetch` to extract detailed content from the most promising results.
   - Prioritize authoritative sources (official sites, reputable media, academic sources).
   - Focus on: key facts, statistics, timelines, pros/cons, trends, notable examples.

3. **Structure findings** — For each source, extract:
   - Title and source URL
   - Key points and data
   - Any quotes or statistics worth citing

> **Tip**: If the research turns out thin, inform the user and suggest broadening the topic before proceeding.

---

## Phase 2: Outline

**Goal**: Organize research into a coherent slide deck structure.

1. **Determine deck scope** — If the user didn't specify, assume 8–14 slides (a standard pitch/overview deck):
   - 1 Title slide
   - 1 Agenda / Overview slide
   - 4–8 Content slides (covering key findings, data, analysis)
   - 1 Summary / Key Takeaways slide
   - 1 Q&A or Thank You slide

2. **Design a slide-by-slide outline** with:
   - Slide title
   - Content type (text, data/chart, comparison, timeline, etc.)
   - Key bullet points or data to include
   - Source citations where appropriate

3. **Confirm outline with user** — Present the outline and ask for approval before proceeding to generation. If the user wants changes, iterate.

---

## Phase 3: PPT Generation

**Goal**: Create a polished PowerPoint using the pptx skill.

1. **Invoke the pptx skill** — Follow the **Creating from Scratch** workflow in the pptx skill (`pptxgenjs.md`).

2. **Design decisions**:
   - Use the pptx skill's design palette recommendations — pick colors that match the **topic** (not generic blue).
   - Choose a font pairing from the pptx skill's typography guide.
   - Vary slide layouts: title, two-column, icon + text rows, comparison, data callout, timeline.
   - Follow the "sandwich" visual motif: dark title/conclusion slides, light content slides.
   - Every slide needs a visual element — never plain title + bullets.

3. **Include citations** — Add a source URL or attribution at the bottom of each slide where specific data/statistics are presented (small, muted text, ~8pt).

4. **Output file** — Save the PPTX file in the format: `<topic-slug>_research.pptx` in the current directory. Tell the user the output path.

---

## Phase 4: QA (Required)

**Follow the pptx skill's QA process — this is not optional.**

1. **Content QA**: Extract text to verify completeness and accuracy.
   ```bash
   python -m markitdown <output.pptx>
   ```
   - Check for missing sections, wrong ordering, typos.
   - Verify all sources/statistics from the research phase made it into the deck.

2. **Visual QA**: Convert to images and inspect (use subagents for fresh eyes).
   ```bash
   python scripts/office/soffice.py --headless --convert-to pdf <output.pptx>
   pdftoppm -jpeg -r 150 output.pdf slide
   ```

3. **Fix and re-verify** — Do not declare success until at least one fix-and-verify cycle is complete.

---

## Dependencies

- The **pptx** skill must be installed at `.claude/skills/pptx/`
- pptx skill dependencies (see pptx/SKILL.md)
- WebSearch and WebFetch tools (built-in)

---

## Example Usage

User: *"Research the current state of AI in healthcare and create a presentation"*

Skill execution:
1. WebSearch: "AI healthcare applications 2026", "AI medical diagnosis latest developments", "AI healthcare market statistics 2026"
2. WebFetch: Deep-read 4-5 best results
3. Extract: Key stats, major companies, regulatory landscape, case studies
4. Outline: 12-slide deck (Title → Agenda → Market Overview → Key Applications → Diagnosis → Drug Discovery → Telemedicine → Challenges → Future Trends → Case Studies → Takeaways → Q&A)
5. pptx skill: Generate with medical/health color palette (teal/white/blue)
6. QA: Extract text → render images → fix issues → verify
7. Output: `ai-healthcare_research.pptx`

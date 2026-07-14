/**
 * Back-compat re-exports — AI provider is Mistral.
 * Prefer importing from @/lib/ai/mistral going forward.
 */
export {
  analyzeReportWithClaude,
  analyzeReportWithMistral,
  isAiConfigured,
  isClaudeConfigured,
  mockAnalyzeReport,
  streamFollowUpChat,
} from "@/lib/ai/mistral";

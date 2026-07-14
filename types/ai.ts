export type FlaggedValue = {
  name: string;
  value: string;
  referenceRange?: string;
  severity: "low" | "moderate" | "high" | "info";
  explanation: string;
};

export type ReportAnalysis = {
  summary: string;
  flaggedValues: FlaggedValue[];
  questionsForDoctor: string[];
  model: string;
  analyzedAt: string;
};

export type AiInsightListItem = {
  id: string;
  recordId: string;
  recordTitle: string;
  recordType: string;
  summary: string;
  flaggedCount: number;
  model: string;
  createdAt: string;
};

export type AiInsightDetail = AiInsightListItem & {
  flaggedValues: FlaggedValue[];
  questionsForDoctor: string[];
  sourceExcerpt?: string | null;
};

/**
 * Shared TypeScript types for MediChain AI.
 * Domain models for records, users, and chain metadata will expand in later prompts.
 */

export type ThemeMode = "light" | "dark" | "system";

export interface NavLink {
  href: string;
  label: string;
}

import type { Role } from "@prisma/client";
import {
  Building2,
  Stethoscope,
  UserRound,
  type LucideIcon,
} from "lucide-react";

export const ROLE_OPTIONS: {
  value: Role;
  title: string;
  description: string;
  Icon: LucideIcon;
}[] = [
  {
    value: "PATIENT",
    title: "Patient",
    description:
      "Own your records, grant access, and get AI summaries of your health history.",
    Icon: UserRound,
  },
  {
    value: "DOCTOR",
    title: "Doctor",
    description:
      "Request patient access, review shared records, and collaborate with care teams.",
    Icon: Stethoscope,
  },
  {
    value: "HOSPITAL_ADMIN",
    title: "Hospital admin",
    description:
      "Manage facility access policies, staff linkage, and institutional workflows.",
    Icon: Building2,
  },
];

export function roleLabel(role: Role): string {
  switch (role) {
    case "PATIENT":
      return "Patient";
    case "DOCTOR":
      return "Doctor";
    case "HOSPITAL_ADMIN":
      return "Hospital admin";
    default:
      return role;
  }
}

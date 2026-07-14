import {
  Activity,
  Brain,
  FileStack,
  KeyRound,
  LayoutDashboard,
  ScrollText,
  Siren,
  type LucideIcon,
} from "lucide-react";

export type PatientNavItem = {
  href: string;
  label: string;
  icon: LucideIcon;
  placeholder?: boolean;
};

export const PATIENT_NAV: PatientNavItem[] = [
  { href: "/dashboard", label: "Overview", icon: LayoutDashboard },
  { href: "/dashboard/records", label: "My Records", icon: FileStack },
  { href: "/dashboard/permissions", label: "Permissions", icon: KeyRound },
  { href: "/dashboard/emergency", label: "Emergency Access", icon: Siren },
  {
    href: "/dashboard/insights",
    label: "AI Insights",
    icon: Brain,
  },
  {
    href: "/dashboard/audit",
    label: "Audit Log",
    icon: ScrollText,
  },
];

export function isPatientNavActive(pathname: string, href: string) {
  if (href === "/dashboard") {
    return pathname === "/dashboard";
  }
  return pathname === href || pathname.startsWith(`${href}/`);
}

// Keep Activity export used-friendly for other modules
export { Activity };

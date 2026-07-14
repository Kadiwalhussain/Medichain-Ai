import type { Role } from "@prisma/client";

export function dashboardPathForRole(role: Role): string {
  switch (role) {
    case "PATIENT":
      return "/dashboard";
    case "DOCTOR":
      return "/dashboard/doctor";
    case "HOSPITAL_ADMIN":
      return "/dashboard/hospital";
    default:
      return "/dashboard";
  }
}

export function postAuthRedirect(role: Role, walletAddress: string | null) {
  if (!walletAddress) {
    return "/onboarding/wallet";
  }
  return dashboardPathForRole(role);
}

import { AmbientBg } from "@/components/landing/ambient-bg";
import { Footer } from "@/components/shared/footer";
import { Navbar } from "@/components/shared/navbar";

export default function MarketingLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <div className="relative flex min-h-screen flex-col bg-background text-foreground">
      <AmbientBg />
      <Navbar />
      <main className="relative z-[1] flex-1 overflow-x-hidden">{children}</main>
      <div className="relative z-[1]">
        <Footer />
      </div>
    </div>
  );
}

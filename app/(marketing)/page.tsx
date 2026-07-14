import {
  Features,
  FinalCta,
  Hero,
  Philosophy,
  Problem,
  Solution,
  Stats,
} from "@/components/landing";

export default function HomePage() {
  return (
    <>
      <Hero />
      <Problem />
      <Solution />
      <Features />
      <Stats />
      <Philosophy />
      <FinalCta />
    </>
  );
}

import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Euromercatum",
  description:
    "Public procurement intelligence across PNCP (Brazil) and TED (European Union)",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}

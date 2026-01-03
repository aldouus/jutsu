import type { Metadata } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import "./globals.css";
import { BottomBar } from "@/components/layout/bottom-bar";
import { BottomBarProvider } from "@/components/layout/bottom-bar/context";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: "Jutsu",
  description: "Jujutsu Repository Hosting Platform",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body
        className={`${geistSans.variable} ${geistMono.variable} antialiased`}
      >
        <BottomBarProvider>
          {children}
          <BottomBar />
        </BottomBarProvider>
      </body>
    </html>
  );
}

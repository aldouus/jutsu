import type { Metadata } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import { Suspense } from "react";
import "./globals.css";
import { Providers } from "@/app/providers";
import { AppBottomBarShell } from "@/components/layout";
import { AuthButtonsLoader } from "@/components/layout/auth-buttons-loader";
import { AuthButtons } from "@/components/layout/bottom-bar/items";
import { ToastProvider } from "@/components/ui/toast";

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
    <html lang="en" suppressHydrationWarning>
      <head>
        <script
          // biome-ignore lint/security/noDangerouslySetInnerHtml: Safe inline script for auth state preload
          dangerouslySetInnerHTML={{
            __html: `
              (function() {
                try {
                  var cookies = document.cookie.split('; ');
                  var userCookie = cookies.find(function(c) {
                    return c.startsWith('jutsu-user=');
                  });
                  if (userCookie) {
                    var userData = JSON.parse(decodeURIComponent(userCookie.split('=')[1]));
                    window.__JUTSU_USER__ = userData;
                  }
                } catch (e) {}
              })();
            `,
          }}
        />
      </head>
      <body
        className={`${geistSans.variable} ${geistMono.variable} antialiased`}
      >
        <Providers>
          <Suspense>
            <AppBottomBarShell
              userSlot={
                <Suspense fallback={<AuthButtons />}>
                  <AuthButtonsLoader />
                </Suspense>
              }
            >
              {children}
            </AppBottomBarShell>
          </Suspense>
          <ToastProvider position="top-center" />
        </Providers>
      </body>
    </html>
  );
}

import type { Metadata } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import { Suspense } from "react";
import "./globals.css";
import { Providers } from "@/app/providers";
import { AppBottomBarShell } from "@/components/layout";
import { AuthButtonsLoader } from "@/components/layout/auth-buttons-loader";
import { BottomBarDisplayModeProvider } from "@/components/layout/bottom-bar/display-mode-context";
import { BottomBarSizeProvider } from "@/components/layout/bottom-bar/size-context";
import { AuthButtons } from "@/components/layout/bottom-bar/items";
import { DisplayModeLoader } from "@/components/layout/display-mode-loader";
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
  title: { default: "Jutsu", template: "%s · Jutsu" },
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
        <link rel="manifest" href="/manifest.json" />
        <meta name="theme-color" content="#0a0a0a" />
        <meta name="apple-mobile-web-app-capable" content="yes" />
        <meta
          name="apple-mobile-web-app-status-bar-style"
          content="black-translucent"
        />
        <link rel="apple-touch-icon" href="/icons/icon-192.svg" />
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
          <BottomBarSizeProvider>
            <Suspense
              fallback={
                <BottomBarDisplayModeProvider initialMode="text_and_icons">
                  <AppBottomBarShell userSlot={<AuthButtons />}>
                    {children}
                  </AppBottomBarShell>
                </BottomBarDisplayModeProvider>
              }
            >
              <DisplayModeLoader>
                <AppBottomBarShell
                  userSlot={
                    <Suspense fallback={<AuthButtons />}>
                      <AuthButtonsLoader />
                    </Suspense>
                  }
                >
                  {children}
                </AppBottomBarShell>
              </DisplayModeLoader>
            </Suspense>
          </BottomBarSizeProvider>
          <ToastProvider position="top-center" />
        </Providers>
      </body>
    </html>
  );
}

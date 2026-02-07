"use client";

import {
  CameraIcon,
  HomeIcon,
  Loader2Icon,
  LogOutIcon,
  ShieldCheckIcon,
  ShieldOffIcon,
  TrashIcon,
} from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useRef, useState, useTransition } from "react";
import { toastManager } from "@/components/ui/toast";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import {
  deleteAvatarAction,
  disable2faAction,
  enable2faAction,
  logoutAction,
  setup2faAction,
  updateProfileAction,
  uploadAvatarAction,
} from "./actions";

interface ProfileSettingsClientProps {
  user: {
    id: string;
    username: string;
    email: string;
    firstName: string;
    lastName: string;
    avatarUrl?: string;
    totpEnabled: boolean;
  };
}

export function ProfileSettingsClient({ user }: ProfileSettingsClientProps) {
  const router = useRouter();
  const fileInputRef = useRef<HTMLInputElement>(null);
  const [isPending, startTransition] = useTransition();
  const [isUploading, setIsUploading] = useState(false);

  const [firstName, setFirstName] = useState(user.firstName);
  const [lastName, setLastName] = useState(user.lastName);
  const [avatarUrl, setAvatarUrl] = useState(user.avatarUrl);

  const [totpEnabled, setTotpEnabled] = useState(user.totpEnabled);
  const [setupData, setSetupData] = useState<{
    secret: string;
    provisioningUri: string;
    backupCodes: string[];
  } | null>(null);
  const [totpCode, setTotpCode] = useState("");
  const [is2faPending, start2faTransition] = useTransition();

  useBottomBarLayout({
    left: (
      <Button variant="ghost" size="sm" render={<Link href="/" />}>
        <HomeIcon className="size-4" />
        Home
      </Button>
    ),
    center: (
      <Button
        variant="ghost"
        size="sm"
        render={<Link href={`/${user.username}`} />}
      >
        View Profile
      </Button>
    ),
  });

  const initials =
    `${firstName[0] ?? ""}${lastName[0] ?? user.username[0] ?? ""}`.toUpperCase();

  const handleAvatarClick = () => {
    fileInputRef.current?.click();
  };

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.type.startsWith("image/")) {
      toastManager.add({ title: "Please select an image file", type: "error" });
      return;
    }

    if (file.size > 5 * 1024 * 1024) {
      toastManager.add({ title: "File size must be less than 5MB", type: "error" });
      return;
    }

    setIsUploading(true);

    const formData = new FormData();
    formData.append("avatar", file);

    const result = await uploadAvatarAction(user.id, formData);

    if (result.success && result.avatarUrls) {
      setAvatarUrl(result.avatarUrls["512"] ?? result.avatarUrls["64"]);
      toastManager.add({ title: "Avatar uploaded successfully", type: "success" });
      router.refresh();
    } else {
      toastManager.add({ title: result.error ?? "Failed to upload avatar", type: "error" });
    }

    setIsUploading(false);
    if (fileInputRef.current) {
      fileInputRef.current.value = "";
    }
  };

  const handleDeleteAvatar = async () => {
    setIsUploading(true);

    const result = await deleteAvatarAction(user.id);

    if (result.success) {
      setAvatarUrl(undefined);
      toastManager.add({ title: "Avatar removed successfully", type: "success" });
      router.refresh();
    } else {
      toastManager.add({ title: result.error ?? "Failed to delete avatar", type: "error" });
    }

    setIsUploading(false);
  };

  const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();

    startTransition(async () => {
      const result = await updateProfileAction(user.id, {
        first_name: firstName,
        last_name: lastName,
      });

      if (result.success) {
        toastManager.add({ title: "Profile updated successfully", type: "success" });
        router.refresh();
      } else {
        toastManager.add({ title: result.error ?? "Failed to update profile", type: "error" });
      }
    });
  };

  return (
    <main className="container mx-auto max-w-2xl p-6">
      <h1 className="mb-8 font-semibold text-2xl">Profile Settings</h1>

      <div className="space-y-8">
        <section>
          <h2 className="mb-4 font-medium text-lg">Avatar</h2>
          <div className="flex items-center gap-4">
            <div className="relative">
              <Avatar className="size-20">
                {avatarUrl && (
                  <AvatarImage src={avatarUrl} alt={user.username} />
                )}
                <AvatarFallback className="text-xl">{initials}</AvatarFallback>
              </Avatar>
              {isUploading && (
                <div className="absolute inset-0 flex items-center justify-center rounded-full bg-background/80">
                  <Loader2Icon className="size-6 animate-spin" />
                </div>
              )}
            </div>
            <div className="flex gap-2">
              <Button
                type="button"
                variant="outline"
                size="sm"
                onClick={handleAvatarClick}
                disabled={isUploading}
              >
                <CameraIcon className="mr-2 size-4" />
                Upload
              </Button>
              {avatarUrl && (
                <Button
                  type="button"
                  variant="outline"
                  size="sm"
                  onClick={handleDeleteAvatar}
                  disabled={isUploading}
                >
                  <TrashIcon className="mr-2 size-4" />
                  Remove
                </Button>
              )}
            </div>
            <input
              ref={fileInputRef}
              type="file"
              accept="image/*"
              onChange={handleFileChange}
              className="hidden"
            />
          </div>
        </section>

        <form onSubmit={handleSubmit} className="space-y-4">
          <section>
            <h2 className="mb-4 font-medium text-lg">Profile Information</h2>
            <div className="grid gap-4 sm:grid-cols-2">
              <Field>
                <FieldLabel>First Name</FieldLabel>
                <Input
                  value={firstName}
                  onChange={(e) => setFirstName(e.target.value)}
                  disabled={isPending}
                />
              </Field>
              <Field>
                <FieldLabel>Last Name</FieldLabel>
                <Input
                  value={lastName}
                  onChange={(e) => setLastName(e.target.value)}
                  disabled={isPending}
                />
              </Field>
            </div>
          </section>

          <section>
            <h2 className="mb-4 font-medium text-lg">Account</h2>
            <div className="space-y-4">
              <Field>
                <FieldLabel>Username</FieldLabel>
                <Input value={user.username} disabled />
              </Field>
              <Field>
                <FieldLabel>Email</FieldLabel>
                <Input value={user.email} disabled />
              </Field>
            </div>
          </section>

          <Button type="submit" disabled={isPending}>
            {isPending ? "Saving..." : "Save Changes"}
          </Button>
        </form>

        <section>
          <h2 className="mb-4 font-medium text-lg">Two-Factor Authentication</h2>
          {totpEnabled ? (
            <div className="space-y-3">
              <div className="flex items-center gap-2 text-sm">
                <ShieldCheckIcon className="size-4 text-green-600" />
                <span>Two-factor authentication is enabled</span>
              </div>
              <div className="flex items-center gap-2">
                <Input
                  type="text"
                  inputMode="numeric"
                  pattern="[0-9]*"
                  placeholder="Enter code to disable"
                  maxLength={6}
                  value={totpCode}
                  onChange={(e) => setTotpCode(e.target.value)}
                  className="w-48"
                  disabled={is2faPending}
                />
                <Button
                  variant="destructive-outline"
                  size="sm"
                  disabled={is2faPending || totpCode.length < 6}
                  onClick={() => {
                    start2faTransition(async () => {
                      const result = await disable2faAction(totpCode);
                      if (result.success) {
                        setTotpEnabled(false);
                        setTotpCode("");
                        toastManager.add({ title: "2FA disabled", type: "success" });
                      } else {
                        toastManager.add({ title: result.error ?? "Failed", type: "error" });
                      }
                    });
                  }}
                >
                  <ShieldOffIcon className="size-4" />
                  Disable 2FA
                </Button>
              </div>
            </div>
          ) : setupData ? (
            <div className="space-y-4">
              <p className="text-muted-foreground text-sm">
                Scan the QR code with your authenticator app, or enter the
                secret manually:
              </p>
              <code className="block rounded-md bg-muted px-3 py-2 font-mono text-sm">
                {setupData.secret}
              </code>
              <div className="flex items-center gap-2">
                <Input
                  type="text"
                  inputMode="numeric"
                  pattern="[0-9]*"
                  placeholder="Enter 6-digit code"
                  maxLength={6}
                  value={totpCode}
                  onChange={(e) => setTotpCode(e.target.value)}
                  className="w-48"
                  disabled={is2faPending}
                  autoFocus
                />
                <Button
                  size="sm"
                  disabled={is2faPending || totpCode.length < 6}
                  onClick={() => {
                    start2faTransition(async () => {
                      const result = await enable2faAction(totpCode);
                      if (result.success) {
                        setTotpEnabled(true);
                        setTotpCode("");
                        toastManager.add({ title: "2FA enabled", type: "success" });
                      } else {
                        toastManager.add({ title: result.error ?? "Failed", type: "error" });
                      }
                    });
                  }}
                >
                  Verify and enable
                </Button>
                <Button
                  variant="ghost"
                  size="sm"
                  onClick={() => {
                    setSetupData(null);
                    setTotpCode("");
                  }}
                >
                  Cancel
                </Button>
              </div>
              {setupData.backupCodes.length > 0 && (
                <div>
                  <p className="mb-2 font-medium text-sm">
                    Save these backup codes in a safe place:
                  </p>
                  <div className="grid grid-cols-2 gap-1 rounded-md bg-muted p-3 font-mono text-sm">
                    {setupData.backupCodes.map((code) => (
                      <span key={code}>{code}</span>
                    ))}
                  </div>
                </div>
              )}
            </div>
          ) : (
            <div className="space-y-3">
              <p className="text-muted-foreground text-sm">
                Add an extra layer of security to your account with a
                time-based one-time password.
              </p>
              <Button
                variant="outline"
                size="sm"
                disabled={is2faPending}
                onClick={() => {
                  start2faTransition(async () => {
                    const result = await setup2faAction();
                    if (result.success && result.secret && result.provisioningUri) {
                      setSetupData({
                        secret: result.secret,
                        provisioningUri: result.provisioningUri,
                        backupCodes: result.backupCodes ?? [],
                      });
                    } else {
                      toastManager.add({ title: result.error ?? "Failed", type: "error" });
                    }
                  });
                }}
              >
                <ShieldCheckIcon className="size-4" />
                Set up 2FA
              </Button>
            </div>
          )}
        </section>

        <section>
          <h2 className="mb-4 font-medium text-lg">Session</h2>
          <form action={logoutAction}>
            <Button type="submit" variant="destructive-outline">
              <LogOutIcon className="mr-2 size-4" />
              Log out
            </Button>
          </form>
        </section>
      </div>
    </main>
  );
}

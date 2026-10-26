"use client";

import {
  CameraIcon,
  CheckCircleIcon,
  HomeIcon,
  Loader2Icon,
  LogOutIcon,
  MailIcon,
  PaletteIcon,
  PlusIcon,
  SendIcon,
  ShieldCheckIcon,
  StarIcon,
  TrashIcon,
  UserIcon,
} from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useRef, useState, useTransition } from "react";
import { BarButton } from "@/components/layout/bottom-bar/bar-button";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { SecuritySettingsSection } from "@/components/security/security-settings-section";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { Switch } from "@/components/ui/switch";
import { toastManager } from "@/components/ui/toast";
import {
  addEmailAction,
  deleteAvatarAction,
  deleteEmailAction,
  logoutAction,
  resendEmailVerificationAction,
  setPrimaryEmailAction,
  updateProfileAction,
  updateShowPrivateContributionsAction,
  uploadAvatarAction,
} from "./actions";

interface UserEmailData {
  id: string;
  email: string;
  verified: boolean;
  is_primary: boolean;
  created_at: string;
}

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
  showPrivateContributions: boolean;
  emails: UserEmailData[];
}

export function ProfileSettingsClient({
  user,
  showPrivateContributions: initialShowPrivate,
  emails: initialEmails,
}: ProfileSettingsClientProps) {
  const router = useRouter();
  const fileInputRef = useRef<HTMLInputElement>(null);
  const [isPending, startTransition] = useTransition();
  const [isUploading, setIsUploading] = useState(false);

  const [username, setUsername] = useState(user.username);
  const [firstName, setFirstName] = useState(user.firstName);
  const [lastName, setLastName] = useState(user.lastName);
  const [avatarUrl, setAvatarUrl] = useState(user.avatarUrl);
  const [showPrivateContributions, setShowPrivateContributions] =
    useState(initialShowPrivate);
  const [emails, setEmails] = useState<UserEmailData[]>(initialEmails);
  const [newEmail, setNewEmail] = useState("");
  const [isAddingEmail, setIsAddingEmail] = useState(false);

  useBottomBarLayout({
    left: <BarButton label="Home" icon={HomeIcon} render={<Link href="/" />} />,
    center: (
      <BarButton
        label="View Profile"
        icon={UserIcon}
        render={<Link href={`/${user.username}`} />}
      />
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
      toastManager.add({
        title: "File size must be less than 5MB",
        type: "error",
      });
      return;
    }

    setIsUploading(true);

    const formData = new FormData();
    formData.append("avatar", file);

    const result = await uploadAvatarAction(user.id, formData);

    if (result.success && result.avatarUrls) {
      const url = result.avatarUrls["512"] ?? result.avatarUrls["64"];
      setAvatarUrl(url ? `${url}?t=${Date.now()}` : url);
      toastManager.add({
        title: "Avatar uploaded successfully",
        type: "success",
      });
      router.refresh();
    } else {
      toastManager.add({
        title: result.error ?? "Failed to upload avatar",
        type: "error",
      });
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
      toastManager.add({
        title: "Avatar removed successfully",
        type: "success",
      });
      router.refresh();
    } else {
      toastManager.add({
        title: result.error ?? "Failed to delete avatar",
        type: "error",
      });
    }

    setIsUploading(false);
  };

  const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();

    startTransition(async () => {
      const usernameChanged = username !== user.username;
      const result = await updateProfileAction(user.id, {
        first_name: firstName,
        last_name: lastName,
        ...(usernameChanged && { username }),
      });

      if (result.success) {
        toastManager.add({
          title: "Profile updated successfully",
          type: "success",
        });
        if (usernameChanged) {
          router.push(`/${username}`);
        } else {
          router.refresh();
        }
      } else {
        toastManager.add({
          title: result.error ?? "Failed to update profile",
          type: "error",
        });
      }
    });
  };

  const handleAddEmail = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newEmail.trim()) return;
    setIsAddingEmail(true);

    const result = await addEmailAction(newEmail.trim());

    if (result.success && result.email) {
      const addedEmail = result.email;
      setEmails((curr) => [...curr, addedEmail]);
      setNewEmail("");
      toastManager.add({ title: "Verification email sent", type: "success" });
    } else {
      toastManager.add({
        title: result.error ?? "Failed to add email",
        type: "error",
      });
    }

    setIsAddingEmail(false);
  };

  const handleDeleteEmail = async (id: string) => {
    const result = await deleteEmailAction(id);

    if (result.success) {
      setEmails((curr) => curr.filter((e) => e.id !== id));
      toastManager.add({ title: "Email removed", type: "success" });
    } else {
      toastManager.add({
        title: result.error ?? "Failed to remove email",
        type: "error",
      });
    }
  };

  const handleResendVerification = async (id: string) => {
    const result = await resendEmailVerificationAction(id);

    if (result.success) {
      toastManager.add({
        title: "Verification email sent",
        type: "success",
      });
    } else {
      toastManager.add({
        title: result.error ?? "Failed to resend",
        type: "error",
      });
    }
  };

  const handleSetPrimary = async (id: string) => {
    const result = await setPrimaryEmailAction(id);

    if (result.success) {
      setEmails((curr) => curr.map((e) => ({ ...e, is_primary: e.id === id })));
      toastManager.add({ title: "Primary email updated", type: "success" });
      router.refresh();
    } else {
      toastManager.add({
        title: result.error ?? "Failed to set primary email",
        type: "error",
      });
    }
  };

  return (
    <main className="container mx-auto max-w-2xl px-6 py-10">
      <h1 className="mb-10 font-semibold text-2xl tracking-tight">
        Profile Settings
      </h1>

      <div className="space-y-10">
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
                <div className="absolute inset-0 flex items-center justify-center rounded-lg bg-background/80">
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

        <hr className="border-border" />

        <form onSubmit={handleSubmit} className="space-y-10">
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
                <Input
                  value={username}
                  onChange={(e) => setUsername(e.target.value)}
                  disabled={isPending}
                />
              </Field>
            </div>
          </section>

          <Button type="submit" disabled={isPending}>
            {isPending ? "Saving..." : "Save Changes"}
          </Button>
        </form>

        <hr className="border-border" />

        <section>
          <h2 className="mb-4 font-medium text-lg">
            <MailIcon className="mr-2 inline-block size-5" />
            Email Addresses
          </h2>
          <p className="mb-4 text-muted-foreground text-sm">
            Manage email addresses associated with your account. Your primary
            email is used for account notifications and commit attribution.
          </p>

          <div className="space-y-3">
            {emails.map((email) => (
              <div
                key={email.id}
                className="flex items-center justify-between rounded-lg border p-3"
              >
                <div className="flex items-center gap-2">
                  <span className="text-sm">{email.email}</span>
                  {email.is_primary && (
                    <span className="inline-flex items-center gap-1 rounded-full bg-primary/10 px-2 py-0.5 font-medium text-primary text-xs">
                      <StarIcon className="size-3" />
                      Primary
                    </span>
                  )}
                  {email.verified ? (
                    <span className="inline-flex items-center gap-1 rounded-full bg-green-500/10 px-2 py-0.5 font-medium text-green-700 text-xs dark:text-green-400">
                      <CheckCircleIcon className="size-3" />
                      Verified
                    </span>
                  ) : (
                    <span className="inline-flex items-center gap-1 rounded-full bg-yellow-500/10 px-2 py-0.5 font-medium text-xs text-yellow-700 dark:text-yellow-400">
                      <ShieldCheckIcon className="size-3" />
                      Unverified
                    </span>
                  )}
                </div>
                <div className="flex items-center gap-1">
                  {!email.verified && (
                    <Button
                      type="button"
                      variant="ghost"
                      size="sm"
                      onClick={() => handleResendVerification(email.id)}
                      title="Resend verification"
                    >
                      <SendIcon className="size-4" />
                    </Button>
                  )}
                  {email.verified && !email.is_primary && (
                    <Button
                      type="button"
                      variant="ghost"
                      size="sm"
                      onClick={() => handleSetPrimary(email.id)}
                      title="Set as primary"
                    >
                      <StarIcon className="size-4" />
                    </Button>
                  )}
                  {!email.is_primary && (
                    <Button
                      type="button"
                      variant="ghost"
                      size="sm"
                      onClick={() => handleDeleteEmail(email.id)}
                      title="Remove email"
                    >
                      <TrashIcon className="size-4" />
                    </Button>
                  )}
                </div>
              </div>
            ))}
          </div>

          <form onSubmit={handleAddEmail} className="mt-4 flex gap-2">
            <Input
              type="email"
              placeholder="Add another email address"
              value={newEmail}
              onChange={(e) => setNewEmail(e.target.value)}
              disabled={isAddingEmail}
              className="flex-1"
            />
            <Button type="submit" variant="outline" disabled={isAddingEmail}>
              <PlusIcon className="mr-1 size-4" />
              {isAddingEmail ? "Adding..." : "Add"}
            </Button>
          </form>
        </section>

        <hr className="border-border" />

        <section>
          <h2 className="mb-4 font-medium text-lg">Contributions</h2>
          <div className="flex items-center justify-between">
            <div>
              <p className="text-sm" id="private-contributions-label">
                Show private contributions
              </p>
              <p className="text-muted-foreground text-xs">
                Include contributions to private repositories in your profile
                graph
              </p>
            </div>
            <Switch
              aria-labelledby="private-contributions-label"
              checked={showPrivateContributions}
              onCheckedChange={async (checked) => {
                setShowPrivateContributions(checked);
                const result = await updateShowPrivateContributionsAction(
                  user.id,
                  checked,
                );
                if (!result.success) {
                  setShowPrivateContributions(!checked);
                  toastManager.add({
                    title:
                      result.error ?? "Failed to update contribution settings",
                    type: "error",
                  });
                } else {
                  toastManager.add({
                    title: "Contribution settings updated",
                    type: "success",
                  });
                }
              }}
            />
          </div>
        </section>

        <hr className="border-border" />

        <SecuritySettingsSection totpEnabled={user.totpEnabled} />

        <hr className="border-border" />

        <section>
          <h2 className="mb-4 font-medium text-lg">Appearance</h2>
          <Button
            variant="outline"
            size="sm"
            render={<Link href="/settings/appearance" />}
          >
            <PaletteIcon className="mr-2 size-4" />
            Customize appearance
          </Button>
        </section>

        <hr className="border-border" />

        <section>
          <h2 className="mb-4 font-medium text-lg">Session</h2>
          <Button
            variant="destructive-outline"
            onClick={async () => {
              const result = await logoutAction();
              if (!result.success) {
                toastManager.add({
                  title: result.error ?? "Logout failed. Please try again.",
                  type: "error",
                });
                return;
              }
              delete window.__JUTSU_USER__;
              window.location.href = "/";
            }}
          >
            <LogOutIcon className="mr-2 size-4" />
            Log out
          </Button>
        </section>
      </div>
    </main>
  );
}

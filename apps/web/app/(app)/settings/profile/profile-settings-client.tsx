"use client";

import {
  CameraIcon,
  HomeIcon,
  Loader2Icon,
  LogOutIcon,
  PaletteIcon,
  TrashIcon,
  UserIcon,
} from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useRef, useState, useTransition } from "react";
import { toastManager } from "@/components/ui/toast";
import { BarButton } from "@/components/layout/bottom-bar/bar-button";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { SecuritySettingsSection } from "@/components/security/security-settings-section";
import {
  deleteAvatarAction,
  logoutAction,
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

  useBottomBarLayout({
    left: (
      <BarButton
        label="Home"
        icon={HomeIcon}
        render={<Link href="/" />}
      />
    ),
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
      setAvatarUrl(result.avatarUrls["512"] ?? result.avatarUrls["64"]);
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
      const result = await updateProfileAction(user.id, {
        first_name: firstName,
        last_name: lastName,
      });

      if (result.success) {
        toastManager.add({
          title: "Profile updated successfully",
          type: "success",
        });
        router.refresh();
      } else {
        toastManager.add({
          title: result.error ?? "Failed to update profile",
          type: "error",
        });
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

        <SecuritySettingsSection totpEnabled={user.totpEnabled} />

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

defmodule Jutsu.ReposFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Jutsu.Repos` context.
  """

  @doc """
  Generate a repository.
  """
  def repository_fixture(attrs \\ %{}) do
    {:ok, repository} =
      attrs
      |> Enum.into(%{
        description: "some description",
        name: "some name",
        url: "some url",
        visibility: :private
      })
      |> Jutsu.Repos.create_repository()

    repository
  end

  @doc """
  Generate a repository_collaborator.
  """
  def repository_collaborator_fixture(attrs \\ %{}) do
    {:ok, repository_collaborator} =
      attrs
      |> Enum.into(%{
        granted_at: ~U[2025-09-15 14:13:00.000000Z],
        subject_id: "7488a646-e31f-11e4-aace-600308960662",
        subject_type: "some subject_type"
      })
      |> Jutsu.Repos.create_repository_collaborator()

    repository_collaborator
  end

  @doc """
  Generate a bookmark.
  """
  def bookmark_fixture(attrs \\ %{}) do
    {:ok, bookmark} =
      attrs
      |> Enum.into(%{
        name: "some name"
      })
      |> Jutsu.Repos.Bookmarks.create()

    bookmark
  end

  @doc """
  Generate a file.
  """
  def file_fixture(attrs \\ %{}) do
    attrs = ensure_repository_id(attrs)

    {:ok, file} =
      attrs
      |> Enum.into(%{
        path: "some path"
      })
      |> Jutsu.Repos.Files.create()

    file
  end

  @doc """
  Generate a blob.
  """
  def blob_fixture(attrs \\ %{}) do
    {:ok, blob} =
      attrs
      |> Enum.into(%{
        r2_key: "some r2_key",
        sha: "some sha",
        size: 120.5
      })
      |> Jutsu.Repos.Blobs.create()

    blob
  end

  @doc """
  Generate a unique commit sha.
  """
  def unique_commit_sha, do: "some sha#{System.unique_integer([:positive])}"

  @doc """
  Generate a commit.
  """
  def commit_fixture(attrs \\ %{}) do
    attrs = ensure_repository_id(attrs)

    {:ok, commit} =
      attrs
      |> Enum.into(%{
        committed_at: ~U[2025-09-15 14:16:00.000000Z],
        message: "some message",
        sha: unique_commit_sha()
      })
      |> Jutsu.Repos.Commits.create()

    commit
  end

  @doc """
  Generate a commit_parent.
  """
  def commit_parent_fixture(attrs \\ %{}) do
    {:ok, commit_parent} =
      attrs
      |> Enum.into(%{

      })
      |> Jutsu.Repos.Commits.create_parent()

    commit_parent
  end

  @doc """
  Generate a commit_file.
  """
  def commit_file_fixture(attrs \\ %{}) do
    {:ok, commit_file} =
      attrs
      |> Enum.into(%{

      })
      |> Jutsu.Repos.Commits.create_file()

    commit_file
  end

  @doc """
  Generate a pull_request.
  """
  def pull_request_fixture(attrs \\ %{}) do
    {:ok, pull_request} =
      attrs
      |> Enum.into(%{
        closed_at: ~U[2025-09-15 14:22:00.000000Z],
        merged_at: ~U[2025-09-15 14:22:00.000000Z],
        status: "some status",
        title: "some title"
      })
      |> Jutsu.Repos.PullRequests.create()

    pull_request
  end

  @doc """
  Generate a pull_request_assignee.
  """
  def pull_request_assignee_fixture(attrs \\ %{}) do
    {:ok, pull_request_assignee} =
      attrs
      |> Enum.into(%{

      })
      |> Jutsu.Repos.PullRequests.create_assignee()

    pull_request_assignee
  end

  @doc """
  Generate a pull_request_review.
  """
  def pull_request_review_fixture(attrs \\ %{}) do
    {:ok, pull_request_review} =
      attrs
      |> Enum.into(%{
        state: "some state"
      })
      |> Jutsu.Repos.PullRequests.create_review()

    pull_request_review
  end

  @doc """
  Generate a issue.
  """
  def issue_fixture(attrs \\ %{}) do
    {:ok, issue} =
      attrs
      |> Enum.into(%{
        closed_at: ~U[2025-09-15 14:24:00.000000Z],
        status: "some status",
        title: "some title"
      })
      |> Jutsu.Repos.Issues.create()

    issue
  end

  @doc """
  Generate a issue_assignee.
  """
  def issue_assignee_fixture(attrs \\ %{}) do
    {:ok, issue_assignee} =
      attrs
      |> Enum.into(%{

      })
      |> Jutsu.Repos.Issues.create_assignee()

    issue_assignee
  end

  defp ensure_repository_id(attrs) do
    if Map.has_key?(attrs, :repository_id) or Map.has_key?(attrs, "repository_id") do
      attrs
    else
      repo = repository_fixture()
      Map.put(attrs, :repository_id, repo.id)
    end
  end
end

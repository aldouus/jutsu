defmodule Jutsu.ReposFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Jutsu.Repos` context.
  """

  @doc """
  Generate a repository.
  """
  def repository_fixture(attrs \\ %{}) do
    attrs =
      cond do
        Map.has_key?(attrs, :owner_user_id) or Map.has_key?(attrs, "owner_user_id") ->
          attrs

        Map.has_key?(attrs, :owner_team_id) or Map.has_key?(attrs, "owner_team_id") ->
          attrs

        true ->
          Map.put(attrs, :owner_user_id, Jutsu.AccountsFixtures.user_fixture().id)
      end

    {:ok, repository} =
      attrs
      |> Enum.into(%{
        description: "some description",
        name: "some name",
        url: "some-url-#{System.unique_integer([:positive])}",
        visibility: :private
      })
      |> Jutsu.Repos.create_repository()

    repository
  end

  @doc """
  Generate a repository_collaborator.
  """
  def repository_collaborator_fixture(attrs \\ %{}) do
    attrs = ensure_repository_id(attrs)

    attrs =
      if Map.has_key?(attrs, :role_id) or Map.has_key?(attrs, "role_id") do
        attrs
      else
        role = Jutsu.RBACFixtures.role_fixture(%{scope: "repo"})
        Map.put(attrs, :role_id, role.id)
      end

    {:ok, repository_collaborator} =
      attrs
      |> Enum.into(%{
        granted_at: ~U[2025-09-15 14:13:00.000000Z],
        subject_id: "7488a646-e31f-11e4-aace-600308960662",
        subject_type: "user"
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
    attrs =
      if Map.has_key?(attrs, :commit_id) and Map.has_key?(attrs, :parent_commit_id) do
        attrs
      else
        repo = repository_fixture()
        commit = commit_fixture(%{repository_id: repo.id})
        parent = commit_fixture(%{repository_id: repo.id})

        attrs
        |> Map.put_new(:commit_id, commit.id)
        |> Map.put_new(:parent_commit_id, parent.id)
      end

    {:ok, commit_parent} =
      attrs
      |> Jutsu.Repos.Commits.create_parent()

    commit_parent
  end

  @doc """
  Generate a commit_file.
  """
  def commit_file_fixture(attrs \\ %{}) do
    attrs =
      if Map.has_key?(attrs, :commit_id) and Map.has_key?(attrs, :file_id) do
        attrs
      else
        repo = repository_fixture()
        commit = commit_fixture(%{repository_id: repo.id})
        file = file_fixture(%{repository_id: repo.id})

        attrs
        |> Map.put_new(:commit_id, commit.id)
        |> Map.put_new(:file_id, file.id)
      end

    {:ok, commit_file} =
      attrs
      |> Enum.into(%{change_type: "modified"})
      |> Jutsu.Repos.Commits.create_file()

    commit_file
  end

  @doc """
  Generate a pull_request.
  """
  def pull_request_fixture(attrs \\ %{}) do
    attrs = ensure_repository_id(attrs)
    repo_id = attrs[:repository_id] || attrs["repository_id"]

    attrs =
      if Map.has_key?(attrs, :source_bookmark_id) do
        attrs
      else
        source =
          bookmark_fixture(%{
            repository_id: repo_id,
            name: "source-#{System.unique_integer([:positive])}"
          })

        Map.put(attrs, :source_bookmark_id, source.id)
      end

    attrs =
      if Map.has_key?(attrs, :target_bookmark_id) do
        attrs
      else
        target =
          bookmark_fixture(%{
            repository_id: repo_id,
            name: "target-#{System.unique_integer([:positive])}"
          })

        Map.put(attrs, :target_bookmark_id, target.id)
      end

    attrs =
      if Map.has_key?(attrs, :author_id) do
        attrs
      else
        author = Jutsu.AccountsFixtures.user_fixture()
        Map.put(attrs, :author_id, author.id)
      end

    {:ok, pull_request} =
      attrs
      |> Enum.into(%{
        closed_at: ~U[2025-09-15 14:22:00.000000Z],
        merged_at: ~U[2025-09-15 14:22:00.000000Z],
        status: "open",
        title: "some title"
      })
      |> Jutsu.Repos.PullRequests.create()

    pull_request
  end

  @doc """
  Generate a pull_request_assignee.
  """
  def pull_request_assignee_fixture(attrs \\ %{}) do
    attrs =
      if Map.has_key?(attrs, :user_id) and Map.has_key?(attrs, :pull_request_id) do
        attrs
      else
        user = Jutsu.AccountsFixtures.user_fixture()
        pr = pull_request_fixture()

        attrs
        |> Map.put_new(:user_id, user.id)
        |> Map.put_new(:pull_request_id, pr.id)
      end

    {:ok, pull_request_assignee} =
      attrs
      |> Jutsu.Repos.PullRequests.create_assignee()

    pull_request_assignee
  end

  @doc """
  Generate a pull_request_review.
  """
  def pull_request_review_fixture(attrs \\ %{}) do
    attrs =
      if Map.has_key?(attrs, :pull_request_id) do
        attrs
      else
        pr = pull_request_fixture()
        Map.put_new(attrs, :pull_request_id, pr.id)
      end

    {:ok, pull_request_review} =
      attrs
      |> Enum.into(%{
        state: "commented"
      })
      |> Jutsu.Repos.PullRequests.create_review()

    pull_request_review
  end

  @doc """
  Generate an issue.
  """
  def issue_fixture(attrs \\ %{}) do
    attrs = ensure_repository_id(attrs)

    {:ok, issue} =
      attrs
      |> Enum.into(%{
        closed_at: ~U[2025-09-15 14:24:00.000000Z],
        status: "open",
        title: "some title"
      })
      |> Jutsu.Repos.Issues.create()

    issue
  end

  @doc """
  Generate an issue_assignee.
  """
  def issue_assignee_fixture(attrs \\ %{}) do
    attrs =
      if Map.has_key?(attrs, :user_id) and Map.has_key?(attrs, :issue_id) do
        attrs
      else
        user = Jutsu.AccountsFixtures.user_fixture()
        issue = issue_fixture()

        attrs
        |> Map.put_new(:user_id, user.id)
        |> Map.put_new(:issue_id, issue.id)
      end

    {:ok, issue_assignee} =
      attrs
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

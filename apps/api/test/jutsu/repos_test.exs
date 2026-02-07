defmodule Jutsu.ReposTest do
  use Jutsu.DataCase

  alias Jutsu.Repos

  describe "repositories" do
    alias Jutsu.Repos.Repository

    import Jutsu.ReposFixtures

    @invalid_attrs %{name: nil, description: nil, url: nil, visibility: nil}

    test "list_repositories/0 returns all repositories" do
      repository = repository_fixture()
      assert Repos.list_repositories() == [repository]
    end

    test "get_repository!/1 returns the repository with given id" do
      repository = repository_fixture()
      assert Repos.get_repository!(repository.id) == repository
    end

    test "create_repository/1 with valid data creates a repository" do
      valid_attrs = %{name: "some name", description: "some description", url: "some url", visibility: :private}

      assert {:ok, %Repository{} = repository} = Repos.create_repository(valid_attrs)
      assert repository.name == "some name"
      assert repository.description == "some description"
      assert repository.url == "some url"
      assert repository.visibility == :private
    end

    test "create_repository/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Repos.create_repository(@invalid_attrs)
    end

    test "update_repository/2 with valid data updates the repository" do
      repository = repository_fixture()
      update_attrs = %{name: "some updated name", description: "some updated description", url: "some updated url", visibility: :public}

      assert {:ok, %Repository{} = repository} = Repos.update_repository(repository, update_attrs)
      assert repository.name == "some updated name"
      assert repository.description == "some updated description"
      assert repository.url == "some updated url"
      assert repository.visibility == :public
    end

    test "update_repository/2 with invalid data returns error changeset" do
      repository = repository_fixture()
      assert {:error, %Ecto.Changeset{}} = Repos.update_repository(repository, @invalid_attrs)
      assert repository == Repos.get_repository!(repository.id)
    end

    test "delete_repository/1 deletes the repository" do
      repository = repository_fixture()
      assert {:ok, %Repository{}} = Repos.delete_repository(repository)
      assert_raise Ecto.NoResultsError, fn -> Repos.get_repository!(repository.id) end
    end

    test "change_repository/1 returns a repository changeset" do
      repository = repository_fixture()
      assert %Ecto.Changeset{} = Repos.change_repository(repository)
    end
  end

  describe "repository_collaborators" do
    alias Jutsu.Repos.RepositoryCollaborator

    import Jutsu.ReposFixtures

    @invalid_attrs %{subject_type: nil, subject_id: nil, granted_at: nil}

    test "list_repository_collaborators/0 returns all repository_collaborators" do
      repository_collaborator = repository_collaborator_fixture()
      assert Repos.list_repository_collaborators() == [repository_collaborator]
    end

    test "get_repository_collaborator!/1 returns the repository_collaborator with given id" do
      repository_collaborator = repository_collaborator_fixture()
      assert Repos.get_repository_collaborator!(repository_collaborator.id) == repository_collaborator
    end

    test "create_repository_collaborator/1 with valid data creates a repository_collaborator" do
      valid_attrs = %{subject_type: "some subject_type", subject_id: "7488a646-e31f-11e4-aace-600308960662", granted_at: ~U[2025-09-15 14:13:00.000000Z]}

      assert {:ok, %RepositoryCollaborator{} = repository_collaborator} = Repos.create_repository_collaborator(valid_attrs)
      assert repository_collaborator.subject_type == "some subject_type"
      assert repository_collaborator.subject_id == "7488a646-e31f-11e4-aace-600308960662"
      assert repository_collaborator.granted_at == ~U[2025-09-15 14:13:00.000000Z]
    end

    test "create_repository_collaborator/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Repos.create_repository_collaborator(@invalid_attrs)
    end

    test "update_repository_collaborator/2 with valid data updates the repository_collaborator" do
      repository_collaborator = repository_collaborator_fixture()
      update_attrs = %{subject_type: "some updated subject_type", subject_id: "7488a646-e31f-11e4-aace-600308960668", granted_at: ~U[2025-09-16 14:13:00.000000Z]}

      assert {:ok, %RepositoryCollaborator{} = repository_collaborator} = Repos.update_repository_collaborator(repository_collaborator, update_attrs)
      assert repository_collaborator.subject_type == "some updated subject_type"
      assert repository_collaborator.subject_id == "7488a646-e31f-11e4-aace-600308960668"
      assert repository_collaborator.granted_at == ~U[2025-09-16 14:13:00.000000Z]
    end

    test "update_repository_collaborator/2 with invalid data returns error changeset" do
      repository_collaborator = repository_collaborator_fixture()
      assert {:error, %Ecto.Changeset{}} = Repos.update_repository_collaborator(repository_collaborator, @invalid_attrs)
      assert repository_collaborator == Repos.get_repository_collaborator!(repository_collaborator.id)
    end

    test "delete_repository_collaborator/1 deletes the repository_collaborator" do
      repository_collaborator = repository_collaborator_fixture()
      assert {:ok, %RepositoryCollaborator{}} = Repos.delete_repository_collaborator(repository_collaborator)
      assert_raise Ecto.NoResultsError, fn -> Repos.get_repository_collaborator!(repository_collaborator.id) end
    end

    test "change_repository_collaborator/1 returns a repository_collaborator changeset" do
      repository_collaborator = repository_collaborator_fixture()
      assert %Ecto.Changeset{} = Repos.change_repository_collaborator(repository_collaborator)
    end
  end

  describe "bookmarks" do
    alias Jutsu.Repos.Bookmark

    import Jutsu.ReposFixtures

    @invalid_attrs %{name: nil}

    test "list_bookmarks/0 returns all bookmarks" do
      bookmark = bookmark_fixture()
      assert Repos.list_bookmarks() == [bookmark]
    end

    test "get_bookmark!/1 returns the bookmark with given id" do
      bookmark = bookmark_fixture()
      assert Jutsu.Repos.Bookmarks.get!(bookmark.id) == bookmark
    end

    test "create_bookmark/1 with valid data creates a bookmark" do
      valid_attrs = %{name: "some name"}

      assert {:ok, %Bookmark{} = bookmark} = Jutsu.Repos.Bookmarks.create(valid_attrs)
      assert bookmark.name == "some name"
    end

    test "create_bookmark/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Bookmarks.create(@invalid_attrs)
    end

    test "update_bookmark/2 with valid data updates the bookmark" do
      bookmark = bookmark_fixture()
      update_attrs = %{name: "some updated name"}

      assert {:ok, %Bookmark{} = bookmark} = Jutsu.Repos.Bookmarks.update(bookmark, update_attrs)
      assert bookmark.name == "some updated name"
    end

    test "update_bookmark/2 with invalid data returns error changeset" do
      bookmark = bookmark_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Bookmarks.update(bookmark, @invalid_attrs)
      assert bookmark == Jutsu.Repos.Bookmarks.get!(bookmark.id)
    end

    test "delete_bookmark/1 deletes the bookmark" do
      bookmark = bookmark_fixture()
      assert {:ok, %Bookmark{}} = Jutsu.Repos.Bookmarks.delete(bookmark)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.Bookmarks.get!(bookmark.id) end
    end

    test "change_bookmark/1 returns a bookmark changeset" do
      bookmark = bookmark_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.Bookmarks.change(bookmark)
    end
  end

  describe "files" do
    alias Jutsu.Repos.File

    import Jutsu.ReposFixtures

    @invalid_attrs %{path: nil}

    test "list_files/0 returns all files" do
      file = file_fixture()
      assert Repos.list_files() == [file]
    end

    test "get_file!/1 returns the file with given id" do
      file = file_fixture()
      assert Jutsu.Repos.Files.get!(file.id) == file
    end

    test "create_file/1 with valid data creates a file" do
      valid_attrs = %{path: "some path"}

      assert {:ok, %File{} = file} = Jutsu.Repos.Files.create(valid_attrs)
      assert file.path == "some path"
    end

    test "create_file/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Files.create(@invalid_attrs)
    end

    test "update_file/2 with valid data updates the file" do
      file = file_fixture()
      update_attrs = %{path: "some updated path"}

      assert {:ok, %File{} = file} = Jutsu.Repos.Files.update(file, update_attrs)
      assert file.path == "some updated path"
    end

    test "update_file/2 with invalid data returns error changeset" do
      file = file_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Files.update(file, @invalid_attrs)
      assert file == Jutsu.Repos.Files.get!(file.id)
    end

    test "delete_file/1 deletes the file" do
      file = file_fixture()
      assert {:ok, %File{}} = Jutsu.Repos.Files.delete(file)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.Files.get!(file.id) end
    end

    test "change_file/1 returns a file changeset" do
      file = file_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.Files.change(file)
    end
  end

  describe "blobs" do
    alias Jutsu.Repos.Blob

    import Jutsu.ReposFixtures

    @invalid_attrs %{size: nil, sha: nil, r2_key: nil}

    test "list_blobs/0 returns all blobs" do
      blob = blob_fixture()
      assert Jutsu.Repos.Blobs.list() == [blob]
    end

    test "get_blob!/1 returns the blob with given id" do
      blob = blob_fixture()
      assert Jutsu.Repos.Blobs.get!(blob.id) == blob
    end

    test "create_blob/1 with valid data creates a blob" do
      valid_attrs = %{size: 120.5, sha: "some sha", r2_key: "some r2_key"}

      assert {:ok, %Blob{} = blob} = Jutsu.Repos.Blobs.create(valid_attrs)
      assert blob.size == 120.5
      assert blob.sha == "some sha"
      assert blob.r2_key == "some r2_key"
    end

    test "create_blob/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Blobs.create(@invalid_attrs)
    end

    test "update_blob/2 with valid data updates the blob" do
      blob = blob_fixture()
      update_attrs = %{size: 456.7, sha: "some updated sha", r2_key: "some updated r2_key"}

      assert {:ok, %Blob{} = blob} = Jutsu.Repos.Blobs.update(blob, update_attrs)
      assert blob.size == 456.7
      assert blob.sha == "some updated sha"
      assert blob.r2_key == "some updated r2_key"
    end

    test "update_blob/2 with invalid data returns error changeset" do
      blob = blob_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Blobs.update(blob, @invalid_attrs)
      assert blob == Jutsu.Repos.Blobs.get!(blob.id)
    end

    test "delete_blob/1 deletes the blob" do
      blob = blob_fixture()
      assert {:ok, %Blob{}} = Jutsu.Repos.Blobs.delete(blob)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.Blobs.get!(blob.id) end
    end

    test "change_blob/1 returns a blob changeset" do
      blob = blob_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.Blobs.change(blob)
    end
  end

  describe "commits" do
    alias Jutsu.Repos.Commit

    import Jutsu.ReposFixtures

    @invalid_attrs %{message: nil, sha: nil, committed_at: nil}

    test "list_commits/0 returns all commits" do
      commit = commit_fixture()
      assert Repos.list_commits() == [commit]
    end

    test "get_commit!/1 returns the commit with given id" do
      commit = commit_fixture()
      assert Jutsu.Repos.Commits.get!(commit.id) == commit
    end

    test "create_commit/1 with valid data creates a commit" do
      valid_attrs = %{message: "some message", sha: "some sha", committed_at: ~U[2025-09-15 14:16:00.000000Z]}

      assert {:ok, %Commit{} = commit} = Jutsu.Repos.Commits.create(valid_attrs)
      assert commit.message == "some message"
      assert commit.sha == "some sha"
      assert commit.committed_at == ~U[2025-09-15 14:16:00.000000Z]
    end

    test "create_commit/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Commits.create(@invalid_attrs)
    end

    test "update_commit/2 with valid data updates the commit" do
      commit = commit_fixture()
      update_attrs = %{message: "some updated message", sha: "some updated sha", committed_at: ~U[2025-09-16 14:16:00.000000Z]}

      assert {:ok, %Commit{} = commit} = Jutsu.Repos.Commits.update(commit, update_attrs)
      assert commit.message == "some updated message"
      assert commit.sha == "some updated sha"
      assert commit.committed_at == ~U[2025-09-16 14:16:00.000000Z]
    end

    test "update_commit/2 with invalid data returns error changeset" do
      commit = commit_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Commits.update(commit, @invalid_attrs)
      assert commit == Jutsu.Repos.Commits.get!(commit.id)
    end

    test "delete_commit/1 deletes the commit" do
      commit = commit_fixture()
      assert {:ok, %Commit{}} = Jutsu.Repos.Commits.delete(commit)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.Commits.get!(commit.id) end
    end

    test "change_commit/1 returns a commit changeset" do
      commit = commit_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.Commits.change(commit)
    end
  end

  describe "commit_parents" do
    alias Jutsu.Repos.CommitParent

    import Jutsu.ReposFixtures

    @invalid_attrs %{}

    test "list_commit_parents/0 returns all commit_parents" do
      commit_parent = commit_parent_fixture()
      assert Jutsu.Repos.Commits.list_parents() == [commit_parent]
    end

    test "get_commit_parent!/1 returns the commit_parent with given id" do
      commit_parent = commit_parent_fixture()
      assert Jutsu.Repos.Commits.get_parent!(commit_parent.id) == commit_parent
    end

    test "create_commit_parent/1 with valid data creates a commit_parent" do
      valid_attrs = %{}

      assert {:ok, %CommitParent{} = commit_parent} = Jutsu.Repos.Commits.create_parent(valid_attrs)
    end

    test "create_commit_parent/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Commits.create_parent(@invalid_attrs)
    end

    test "update_commit_parent/2 with valid data updates the commit_parent" do
      commit_parent = commit_parent_fixture()
      update_attrs = %{}

      assert {:ok, %CommitParent{} = commit_parent} = Jutsu.Repos.Commits.update_parent(commit_parent, update_attrs)
    end

    test "update_commit_parent/2 with invalid data returns error changeset" do
      commit_parent = commit_parent_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Commits.update_parent(commit_parent, @invalid_attrs)
      assert commit_parent == Jutsu.Repos.Commits.get_parent!(commit_parent.id)
    end

    test "delete_commit_parent/1 deletes the commit_parent" do
      commit_parent = commit_parent_fixture()
      assert {:ok, %CommitParent{}} = Jutsu.Repos.Commits.delete_parent(commit_parent)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.Commits.get_parent!(commit_parent.id) end
    end

    test "change_commit_parent/1 returns a commit_parent changeset" do
      commit_parent = commit_parent_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.Commits.change_parent(commit_parent)
    end
  end

  describe "commit_files" do
    alias Jutsu.Repos.CommitFile

    import Jutsu.ReposFixtures

    @invalid_attrs %{}

    test "list_commit_files/0 returns all commit_files" do
      commit_file = commit_file_fixture()
      assert Jutsu.Repos.Commits.list_files() == [commit_file]
    end

    test "get_commit_file!/1 returns the commit_file with given id" do
      commit_file = commit_file_fixture()
      assert Jutsu.Repos.Commits.get_file!(commit_file.id) == commit_file
    end

    test "create_commit_file/1 with valid data creates a commit_file" do
      valid_attrs = %{}

      assert {:ok, %CommitFile{} = commit_file} = Jutsu.Repos.Commits.create_file(valid_attrs)
    end

    test "create_commit_file/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Commits.create_file(@invalid_attrs)
    end

    test "update_commit_file/2 with valid data updates the commit_file" do
      commit_file = commit_file_fixture()
      update_attrs = %{}

      assert {:ok, %CommitFile{} = commit_file} = Jutsu.Repos.Commits.update_file(commit_file, update_attrs)
    end

    test "update_commit_file/2 with invalid data returns error changeset" do
      commit_file = commit_file_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Commits.update_file(commit_file, @invalid_attrs)
      assert commit_file == Jutsu.Repos.Commits.get_file!(commit_file.id)
    end

    test "delete_commit_file/1 deletes the commit_file" do
      commit_file = commit_file_fixture()
      assert {:ok, %CommitFile{}} = Jutsu.Repos.Commits.delete_file(commit_file)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.Commits.get_file!(commit_file.id) end
    end

    test "change_commit_file/1 returns a commit_file changeset" do
      commit_file = commit_file_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.Commits.change_file(commit_file)
    end
  end

  describe "pull_requests" do
    alias Jutsu.Repos.PullRequest

    import Jutsu.ReposFixtures

    @invalid_attrs %{status: nil, title: nil, merged_at: nil, closed_at: nil}

    test "list_pull_requests/0 returns all pull_requests" do
      pull_request = pull_request_fixture()
      assert Repos.list_pull_requests() == [pull_request]
    end

    test "get_pull_request!/1 returns the pull_request with given id" do
      pull_request = pull_request_fixture()
      assert Jutsu.Repos.PullRequests.get!(pull_request.id) == pull_request
    end

    test "create_pull_request/1 with valid data creates a pull_request" do
      valid_attrs = %{status: "some status", title: "some title", merged_at: ~U[2025-09-15 14:22:00.000000Z], closed_at: ~U[2025-09-15 14:22:00.000000Z]}

      assert {:ok, %PullRequest{} = pull_request} = Jutsu.Repos.PullRequests.create(valid_attrs)
      assert pull_request.status == "some status"
      assert pull_request.title == "some title"
      assert pull_request.merged_at == ~U[2025-09-15 14:22:00.000000Z]
      assert pull_request.closed_at == ~U[2025-09-15 14:22:00.000000Z]
    end

    test "create_pull_request/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.PullRequests.create(@invalid_attrs)
    end

    test "update_pull_request/2 with valid data updates the pull_request" do
      pull_request = pull_request_fixture()
      update_attrs = %{status: "some updated status", title: "some updated title", merged_at: ~U[2025-09-16 14:22:00.000000Z], closed_at: ~U[2025-09-16 14:22:00.000000Z]}

      assert {:ok, %PullRequest{} = pull_request} = Jutsu.Repos.PullRequests.update(pull_request, update_attrs)
      assert pull_request.status == "some updated status"
      assert pull_request.title == "some updated title"
      assert pull_request.merged_at == ~U[2025-09-16 14:22:00.000000Z]
      assert pull_request.closed_at == ~U[2025-09-16 14:22:00.000000Z]
    end

    test "update_pull_request/2 with invalid data returns error changeset" do
      pull_request = pull_request_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.PullRequests.update(pull_request, @invalid_attrs)
      assert pull_request == Jutsu.Repos.PullRequests.get!(pull_request.id)
    end

    test "delete_pull_request/1 deletes the pull_request" do
      pull_request = pull_request_fixture()
      assert {:ok, %PullRequest{}} = Jutsu.Repos.PullRequests.delete(pull_request)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.PullRequests.get!(pull_request.id) end
    end

    test "change_pull_request/1 returns a pull_request changeset" do
      pull_request = pull_request_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.PullRequests.change(pull_request)
    end
  end

  describe "pull_request_assignees" do
    alias Jutsu.Repos.PullRequestAssignee

    import Jutsu.ReposFixtures

    @invalid_attrs %{}

    test "list_pull_request_assignees/0 returns all pull_request_assignees" do
      pull_request_assignee = pull_request_assignee_fixture()
      assert Jutsu.Repos.PullRequests.list_assignees() == [pull_request_assignee]
    end

    test "get_pull_request_assignee!/1 returns the pull_request_assignee with given id" do
      pull_request_assignee = pull_request_assignee_fixture()
      assert Jutsu.Repos.PullRequests.get_assignee!(pull_request_assignee.id) == pull_request_assignee
    end

    test "create_pull_request_assignee/1 with valid data creates a pull_request_assignee" do
      valid_attrs = %{}

      assert {:ok, %PullRequestAssignee{} = pull_request_assignee} = Jutsu.Repos.PullRequests.create_assignee(valid_attrs)
    end

    test "create_pull_request_assignee/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.PullRequests.create_assignee(@invalid_attrs)
    end

    test "update_pull_request_assignee/2 with valid data updates the pull_request_assignee" do
      pull_request_assignee = pull_request_assignee_fixture()
      update_attrs = %{}

      assert {:ok, %PullRequestAssignee{} = pull_request_assignee} = Jutsu.Repos.PullRequests.update_assignee(pull_request_assignee, update_attrs)
    end

    test "update_pull_request_assignee/2 with invalid data returns error changeset" do
      pull_request_assignee = pull_request_assignee_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.PullRequests.update_assignee(pull_request_assignee, @invalid_attrs)
      assert pull_request_assignee == Jutsu.Repos.PullRequests.get_assignee!(pull_request_assignee.id)
    end

    test "delete_pull_request_assignee/1 deletes the pull_request_assignee" do
      pull_request_assignee = pull_request_assignee_fixture()
      assert {:ok, %PullRequestAssignee{}} = Jutsu.Repos.PullRequests.delete_assignee(pull_request_assignee)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.PullRequests.get_assignee!(pull_request_assignee.id) end
    end

    test "change_pull_request_assignee/1 returns a pull_request_assignee changeset" do
      pull_request_assignee = pull_request_assignee_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.PullRequests.change_assignee(pull_request_assignee)
    end
  end

  describe "pull_request_reviews" do
    alias Jutsu.Repos.PullRequestReview

    import Jutsu.ReposFixtures

    @invalid_attrs %{state: nil}

    test "list_pull_request_reviews/0 returns all pull_request_reviews" do
      pull_request_review = pull_request_review_fixture()
      assert Jutsu.Repos.PullRequests.list_reviews() == [pull_request_review]
    end

    test "get_pull_request_review!/1 returns the pull_request_review with given id" do
      pull_request_review = pull_request_review_fixture()
      assert Jutsu.Repos.PullRequests.get_review!(pull_request_review.id) == pull_request_review
    end

    test "create_pull_request_review/1 with valid data creates a pull_request_review" do
      valid_attrs = %{state: "some state"}

      assert {:ok, %PullRequestReview{} = pull_request_review} = Jutsu.Repos.PullRequests.create_review(valid_attrs)
      assert pull_request_review.state == "some state"
    end

    test "create_pull_request_review/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.PullRequests.create_review(@invalid_attrs)
    end

    test "update_pull_request_review/2 with valid data updates the pull_request_review" do
      pull_request_review = pull_request_review_fixture()
      update_attrs = %{state: "some updated state"}

      assert {:ok, %PullRequestReview{} = pull_request_review} = Jutsu.Repos.PullRequests.update_review(pull_request_review, update_attrs)
      assert pull_request_review.state == "some updated state"
    end

    test "update_pull_request_review/2 with invalid data returns error changeset" do
      pull_request_review = pull_request_review_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.PullRequests.update_review(pull_request_review, @invalid_attrs)
      assert pull_request_review == Jutsu.Repos.PullRequests.get_review!(pull_request_review.id)
    end

    test "delete_pull_request_review/1 deletes the pull_request_review" do
      pull_request_review = pull_request_review_fixture()
      assert {:ok, %PullRequestReview{}} = Jutsu.Repos.PullRequests.delete_review(pull_request_review)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.PullRequests.get_review!(pull_request_review.id) end
    end

    test "change_pull_request_review/1 returns a pull_request_review changeset" do
      pull_request_review = pull_request_review_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.PullRequests.change_review(pull_request_review)
    end
  end

  describe "issues" do
    alias Jutsu.Repos.Issue

    import Jutsu.ReposFixtures

    @invalid_attrs %{status: nil, title: nil, closed_at: nil}

    test "list_issues/0 returns all issues" do
      issue = issue_fixture()
      assert Repos.list_issues() == [issue]
    end

    test "get_issue!/1 returns the issue with given id" do
      issue = issue_fixture()
      assert Jutsu.Repos.Issues.get!(issue.id) == issue
    end

    test "create_issue/1 with valid data creates a issue" do
      valid_attrs = %{status: "some status", title: "some title", closed_at: ~U[2025-09-15 14:24:00.000000Z]}

      assert {:ok, %Issue{} = issue} = Jutsu.Repos.Issues.create(valid_attrs)
      assert issue.status == "some status"
      assert issue.title == "some title"
      assert issue.closed_at == ~U[2025-09-15 14:24:00.000000Z]
    end

    test "create_issue/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Issues.create(@invalid_attrs)
    end

    test "update_issue/2 with valid data updates the issue" do
      issue = issue_fixture()
      update_attrs = %{status: "some updated status", title: "some updated title", closed_at: ~U[2025-09-16 14:24:00.000000Z]}

      assert {:ok, %Issue{} = issue} = Jutsu.Repos.Issues.update(issue, update_attrs)
      assert issue.status == "some updated status"
      assert issue.title == "some updated title"
      assert issue.closed_at == ~U[2025-09-16 14:24:00.000000Z]
    end

    test "update_issue/2 with invalid data returns error changeset" do
      issue = issue_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Issues.update(issue, @invalid_attrs)
      assert issue == Jutsu.Repos.Issues.get!(issue.id)
    end

    test "delete_issue/1 deletes the issue" do
      issue = issue_fixture()
      assert {:ok, %Issue{}} = Jutsu.Repos.Issues.delete(issue)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.Issues.get!(issue.id) end
    end

    test "change_issue/1 returns a issue changeset" do
      issue = issue_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.Issues.change(issue)
    end
  end

  describe "issue_assignees" do
    alias Jutsu.Repos.IssueAssignee

    import Jutsu.ReposFixtures

    @invalid_attrs %{}

    test "list_issue_assignees/0 returns all issue_assignees" do
      issue_assignee = issue_assignee_fixture()
      assert Jutsu.Repos.Issues.list_assignees() == [issue_assignee]
    end

    test "get_issue_assignee!/1 returns the issue_assignee with given id" do
      issue_assignee = issue_assignee_fixture()
      assert Jutsu.Repos.Issues.get_assignee!(issue_assignee.id) == issue_assignee
    end

    test "create_issue_assignee/1 with valid data creates a issue_assignee" do
      valid_attrs = %{}

      assert {:ok, %IssueAssignee{} = issue_assignee} = Jutsu.Repos.Issues.create_assignee(valid_attrs)
    end

    test "create_issue_assignee/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Issues.create_assignee(@invalid_attrs)
    end

    test "update_issue_assignee/2 with valid data updates the issue_assignee" do
      issue_assignee = issue_assignee_fixture()
      update_attrs = %{}

      assert {:ok, %IssueAssignee{} = issue_assignee} = Jutsu.Repos.Issues.update_assignee(issue_assignee, update_attrs)
    end

    test "update_issue_assignee/2 with invalid data returns error changeset" do
      issue_assignee = issue_assignee_fixture()
      assert {:error, %Ecto.Changeset{}} = Jutsu.Repos.Issues.update_assignee(issue_assignee, @invalid_attrs)
      assert issue_assignee == Jutsu.Repos.Issues.get_assignee!(issue_assignee.id)
    end

    test "delete_issue_assignee/1 deletes the issue_assignee" do
      issue_assignee = issue_assignee_fixture()
      assert {:ok, %IssueAssignee{}} = Jutsu.Repos.Issues.delete_assignee(issue_assignee)
      assert_raise Ecto.NoResultsError, fn -> Jutsu.Repos.Issues.get_assignee!(issue_assignee.id) end
    end

    test "change_issue_assignee/1 returns a issue_assignee changeset" do
      issue_assignee = issue_assignee_fixture()
      assert %Ecto.Changeset{} = Jutsu.Repos.Issues.change_assignee(issue_assignee)
    end
  end
end

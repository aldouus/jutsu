defmodule Jutsu.GitHub.Client do
  @moduledoc """
  HTTP client for the GitHub REST API. Uses Finch for HTTP requests.
  Handles pagination, rate limiting, and authentication.
  """

  require Logger

  @base_url "https://api.github.com"
  @per_page 100

  def get_repository(owner, repo, token \\ nil) do
    get("/repos/#{owner}/#{repo}", token)
  end

  def list_issues(owner, repo, token \\ nil, opts \\ []) do
    params = %{
      "state" => Keyword.get(opts, :state, "all"),
      "per_page" => @per_page,
      "sort" => "created",
      "direction" => "asc"
    }

    paginate_all("/repos/#{owner}/#{repo}/issues", token, params)
  end

  def list_issue_comments(owner, repo, issue_number, token \\ nil) do
    params = %{"per_page" => @per_page}
    paginate_all("/repos/#{owner}/#{repo}/issues/#{issue_number}/comments", token, params)
  end

  def list_pull_requests(owner, repo, token \\ nil, opts \\ []) do
    params = %{
      "state" => Keyword.get(opts, :state, "all"),
      "per_page" => @per_page,
      "sort" => "created",
      "direction" => "asc"
    }

    paginate_all("/repos/#{owner}/#{repo}/pulls", token, params)
  end

  def list_pr_comments(owner, repo, pr_number, token \\ nil) do
    params = %{"per_page" => @per_page}
    paginate_all("/repos/#{owner}/#{repo}/issues/#{pr_number}/comments", token, params)
  end

  def list_pr_reviews(owner, repo, pr_number, token \\ nil) do
    params = %{"per_page" => @per_page}
    paginate_all("/repos/#{owner}/#{repo}/pulls/#{pr_number}/reviews", token, params)
  end

  def list_pr_review_comments(owner, repo, pr_number, token \\ nil) do
    params = %{"per_page" => @per_page}
    paginate_all("/repos/#{owner}/#{repo}/pulls/#{pr_number}/comments", token, params)
  end

  defp get(path, token, params \\ %{}) do
    url = build_url(path, params)
    headers = build_headers(token)

    request = Finch.build(:get, url, headers)

    case Finch.request(request, Jutsu.Finch, receive_timeout: 30_000) do
      {:ok, %Finch.Response{status: 200, body: body, headers: headers}} ->
        {:ok, Jason.decode!(body), headers}

      {:ok, %Finch.Response{status: 403, headers: headers} = resp} ->
        if rate_limited?(headers) do
          wait_for_rate_limit(headers)
          get(path, token, params)
        else
          {:error, {:github_error, 403, resp.body}}
        end

      {:ok, %Finch.Response{status: 429, headers: headers}} ->
        wait_for_rate_limit(headers)
        get(path, token, params)

      {:ok, %Finch.Response{status: status, body: body}} ->
        {:error, {:github_error, status, body}}

      {:error, reason} ->
        {:error, {:http_error, reason}}
    end
  end

  defp paginate_all(path, token, params) do
    paginate_all(path, token, params, [])
  end

  defp paginate_all(path, token, params, acc) do
    case get(path, token, params) do
      {:ok, data, headers} ->
        all = acc ++ data

        case next_page_url(headers) do
          nil ->
            {:ok, all}

          next_url ->
            paginate_all_url(next_url, token, all)
        end

      {:error, _} = error ->
        error
    end
  end

  defp paginate_all_url(url, token, acc) do
    headers = build_headers(token)
    request = Finch.build(:get, url, headers)

    case Finch.request(request, Jutsu.Finch, receive_timeout: 30_000) do
      {:ok, %Finch.Response{status: 200, body: body, headers: resp_headers}} ->
        data = Jason.decode!(body)
        all = acc ++ data

        case next_page_url(resp_headers) do
          nil -> {:ok, all}
          next_url -> paginate_all_url(next_url, token, all)
        end

      {:ok, %Finch.Response{status: 403, headers: resp_headers} = resp} ->
        if rate_limited?(resp_headers) do
          wait_for_rate_limit(resp_headers)
          paginate_all_url(url, token, acc)
        else
          {:error, {:github_error, 403, resp.body}}
        end

      {:ok, %Finch.Response{status: 429, headers: resp_headers}} ->
        wait_for_rate_limit(resp_headers)
        paginate_all_url(url, token, acc)

      {:ok, %Finch.Response{status: status, body: body}} ->
        {:error, {:github_error, status, body}}

      {:error, reason} ->
        {:error, {:http_error, reason}}
    end
  end

  defp build_url(path, params) when map_size(params) == 0 do
    @base_url <> path
  end

  defp build_url(path, params) do
    query = URI.encode_query(params)
    @base_url <> path <> "?" <> query
  end

  defp build_headers(nil) do
    [
      {"accept", "application/vnd.github+json"},
      {"user-agent", "Jutsu/1.0"},
      {"x-github-api-version", "2022-11-28"}
    ]
  end

  defp build_headers(token) do
    [{"authorization", "Bearer #{token}"} | build_headers(nil)]
  end

  defp next_page_url(headers) do
    case List.keyfind(headers, "link", 0) do
      {_, link_value} ->
        link_value
        |> String.split(",")
        |> Enum.find_value(fn part ->
          if String.contains?(part, "rel=\"next\"") do
            case Regex.run(~r/<([^>]+)>/, part) do
              [_, url] -> url
              _ -> nil
            end
          end
        end)

      nil ->
        nil
    end
  end

  defp rate_limited?(headers) do
    case List.keyfind(headers, "x-ratelimit-remaining", 0) do
      {_, "0"} -> true
      _ -> false
    end
  end

  defp wait_for_rate_limit(headers) do
    wait_seconds =
      case List.keyfind(headers, "retry-after", 0) do
        {_, seconds} ->
          String.to_integer(seconds)

        nil ->
          case List.keyfind(headers, "x-ratelimit-reset", 0) do
            {_, reset_time} ->
              reset = String.to_integer(reset_time)
              max(reset - System.os_time(:second), 1)

            nil ->
              60
          end
      end

    wait_seconds = min(wait_seconds, 300)
    Logger.warning("GitHub rate limited, waiting #{wait_seconds}s")
    Process.sleep(wait_seconds * 1_000)
  end
end

defmodule Jutsu.Actions.WorkflowParser do
  @moduledoc false

  def parse(yaml_string) when is_binary(yaml_string) do
    case YamlElixir.read_from_string(yaml_string) do
      {:ok, parsed} -> {:ok, parsed}
      {:error, reason} -> {:error, {:yaml_parse_error, reason}}
    end
  end

  def matches_event?(workflow, event_name, event_data \\ %{}) do
    case get_in(workflow, ["on"]) || get_in(workflow, [true]) do
      nil ->
        false

      triggers when is_binary(triggers) ->
        triggers == event_name

      triggers when is_list(triggers) ->
        event_name in triggers

      triggers when is_map(triggers) ->
        case Map.get(triggers, event_name) do
          nil -> false
          true -> true
          config when is_map(config) -> matches_event_config?(event_name, config, event_data)
          _ -> true
        end
    end
  end

  defp matches_event_config?("push", config, event_data) do
    ref = event_data[:ref] || event_data["ref"] || ""

    branches = Map.get(config, "branches", [])
    tags = Map.get(config, "tags", [])
    paths = Map.get(config, "paths", [])

    branch_match = branches == [] or match_ref_patterns?(ref, "refs/heads/", branches)
    tag_match = tags == [] or match_ref_patterns?(ref, "refs/tags/", tags)
    path_match = paths == [] or match_path_patterns?(event_data[:changed_files] || [], paths)

    (branches != [] and branch_match) or
      (tags != [] and tag_match) or
      (branches == [] and tags == [] and path_match)
  end

  defp matches_event_config?("pull_request", config, event_data) do
    types = Map.get(config, "types", ["opened", "synchronize", "reopened"])
    action = event_data[:action] || event_data["action"] || "opened"
    action in types
  end

  defp matches_event_config?(_event, _config, _data), do: true

  defp match_ref_patterns?(ref, prefix, patterns) do
    name = String.replace_prefix(ref, prefix, "")

    Enum.any?(patterns, fn pattern ->
      if String.contains?(pattern, "*") do
        case glob_to_regex(pattern) do
          {:ok, regex} -> Regex.match?(regex, name)
          :error -> false
        end
      else
        name == pattern
      end
    end)
  end

  defp match_path_patterns?(changed_files, patterns) do
    Enum.any?(changed_files, fn file ->
      Enum.any?(patterns, fn pattern ->
        if String.contains?(pattern, "*") do
          case glob_to_regex(pattern) do
            {:ok, regex} -> Regex.match?(regex, file)
            :error -> false
          end
        else
          String.starts_with?(file, pattern)
        end
      end)
    end)
  end

  defp glob_to_regex(pattern) when is_binary(pattern) do
    source =
      pattern
      |> String.replace("**", "<<GLOBSTAR>>")
      |> String.replace("*", "<<STAR>>")
      |> Regex.escape()
      |> String.replace("<<GLOBSTAR>>", ".*")
      |> String.replace("<<STAR>>", "[^/]*")

    case Regex.compile("\\A#{source}\\z") do
      {:ok, regex} -> {:ok, regex}
      {:error, _} -> :error
    end
  end

  def extract_jobs(workflow) do
    case Map.get(workflow, "jobs") do
      nil ->
        []

      jobs when is_map(jobs) ->
        Enum.map(jobs, fn {job_id, job_config} ->
          %{
            job_id: job_id,
            name: Map.get(job_config, "name", job_id),
            runs_on: Map.get(job_config, "runs-on", "ubuntu-latest"),
            needs: List.wrap(Map.get(job_config, "needs", [])),
            steps: Map.get(job_config, "steps", []),
            env: Map.get(job_config, "env", %{}),
            if_condition: Map.get(job_config, "if")
          }
        end)
    end
  end

  def workflow_name(workflow) do
    Map.get(workflow, "name", "unnamed")
  end

  def single_job_yaml(workflow, job_id) do
    jobs = Map.get(workflow, "jobs", %{})
    job_config = Map.get(jobs, job_id)

    if job_config do
      Map.put(workflow, "jobs", %{job_id => job_config})
      |> to_yaml()
    else
      nil
    end
  end

  defp to_yaml(map) when is_map(map) do
    map
    |> Enum.map(fn {k, v} -> "#{k}:" <> yaml_value(v, 0) end)
    |> Enum.join("\n")
  end

  defp yaml_value(value, indent) when is_binary(value) do
    if String.contains?(value, "\n") do
      pad = String.duplicate("  ", indent + 1)
      lines = String.split(value, "\n")
      " |\n" <> Enum.map_join(lines, "\n", fn line -> "#{pad}#{line}" end)
    else
      if needs_yaml_quoting?(value) do
        " " <> yaml_quote(value)
      else
        " " <> value
      end
    end
  end

  defp needs_yaml_quoting?(value) do
    String.contains?(value, ": ") or
      String.contains?(value, "#") or
      String.starts_with?(value, ["'", "\"", "{", "[", "*", "&", "!", "|", ">", "%", "@", " "]) or
      String.ends_with?(value, " ") or
      value in ["true", "false", "null", "yes", "no", "on", "off"]
  end

  defp yaml_quote(value) do
    escaped =
      value
      |> String.replace("\\", "\\\\")
      |> String.replace("\"", "\\\"")

    "\"#{escaped}\""
  end

  defp yaml_value(value, _indent) when is_integer(value), do: " #{value}"
  defp yaml_value(value, _indent) when is_float(value), do: " #{value}"
  defp yaml_value(true, _indent), do: " true"
  defp yaml_value(false, _indent), do: " false"
  defp yaml_value(nil, _indent), do: " null"

  defp yaml_value(value, indent) when is_list(value) do
    pad = String.duplicate("  ", indent + 1)

    items =
      Enum.map(value, fn item ->
        case item do
          m when is_map(m) ->
            lines = yaml_map_lines(m, indent + 2)

            case lines do
              [first | rest] ->
                "\n#{pad}- #{first}" <>
                  Enum.map_join(rest, "", fn l -> "\n#{pad}  #{l}" end)

              [] ->
                "\n#{pad}- {}"
            end

          _ ->
            "\n#{pad}-" <> yaml_value(item, indent + 1)
        end
      end)

    Enum.join(items)
  end

  defp yaml_value(value, indent) when is_map(value) do
    pad = String.duplicate("  ", indent + 1)

    lines =
      yaml_map_lines(value, indent + 1)
      |> Enum.map_join("\n", fn l -> "#{pad}#{l}" end)

    "\n" <> lines
  end

  defp yaml_map_lines(map, indent) do
    Enum.map(map, fn {k, v} ->
      "#{k}:" <> yaml_value(v, indent)
    end)
  end
end

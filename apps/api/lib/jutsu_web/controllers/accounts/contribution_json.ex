defmodule JutsuWeb.ContributionJSON do
  def show(%{contributions: contributions}) do
    %{data: contributions}
  end
end

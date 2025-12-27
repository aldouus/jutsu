import "server-only";
import { cache } from "react";
import type {
  CreatePullRequestReviewData,
  UpdatePullRequestReviewData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List pull request reviews
///////////////////////////////////////////////////////////////////////////
export const listPullRequestReviews = cache(() => {
  return query((client) => client.GET("/pull_request_reviews"));
});

///////////////////////////////////////////////////////////////////////////
// Create pull request review
///////////////////////////////////////////////////////////////////////////
export const createPullRequestReview = (
  body: CreatePullRequestReviewData["body"],
) => {
  return query((client) =>
    client.POST("/pull_request_reviews", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get pull request review
///////////////////////////////////////////////////////////////////////////
export const getPullRequestReview = cache((id: string) => {
  return query((client) =>
    client.GET("/pull_request_reviews/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update pull request review
///////////////////////////////////////////////////////////////////////////
export const updatePullRequestReview = (
  id: string,
  body: UpdatePullRequestReviewData["body"],
) => {
  return query((client) =>
    client.PATCH("/pull_request_reviews/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete pull request review
///////////////////////////////////////////////////////////////////////////
export const deletePullRequestReview = (id: string) => {
  return query((client) =>
    client.DELETE("/pull_request_reviews/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};

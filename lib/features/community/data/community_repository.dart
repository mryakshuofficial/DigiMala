import 'package:shared_preferences/shared_preferences.dart';

import '../../workspace/data/local_collection_store.dart';
import '../domain/community_models.dart';

/// Local persistence for posts, comments and reactions.
class CommunityRepository {
  CommunityRepository(SharedPreferences preferences)
    : _posts = LocalCollectionStore<WorkspacePost>(
        preferences,
        'digimala.community.posts.v1',
        WorkspacePost.fromJson,
        (post) => post.toJson(),
      ),
      _comments = LocalCollectionStore<WorkspaceComment>(
        preferences,
        'digimala.community.comments.v1',
        WorkspaceComment.fromJson,
        (comment) => comment.toJson(),
      ),
      _reactions = LocalCollectionStore<PostReaction>(
        preferences,
        'digimala.community.reactions.v1',
        PostReaction.fromJson,
        (reaction) => reaction.toJson(),
      );

  final LocalCollectionStore<WorkspacePost> _posts;
  final LocalCollectionStore<WorkspaceComment> _comments;
  final LocalCollectionStore<PostReaction> _reactions;

  List<WorkspacePost> loadPosts() {
    final seen = <String>{};
    final items = <WorkspacePost>[];
    for (final post in _posts.loadAll()) {
      if (seen.add(post.id)) items.add(post);
    }
    return items;
  }

  List<WorkspaceComment> loadComments() {
    final seen = <String>{};
    final items = <WorkspaceComment>[];
    for (final comment in _comments.loadAll()) {
      if (seen.add(comment.id)) items.add(comment);
    }
    return items;
  }

  List<PostReaction> loadReactions() {
    // One reaction per member per post survives a reload, whatever the file
    // happens to contain.
    final seen = <String>{};
    final items = <PostReaction>[];
    for (final reaction in _reactions.loadAll()) {
      if (seen.add('${reaction.postId}|${reaction.memberId}')) {
        items.add(reaction);
      }
    }
    return items;
  }

  Future<void> savePosts(List<WorkspacePost> posts) => _posts.replaceAll(posts);

  Future<void> saveComments(List<WorkspaceComment> comments) =>
      _comments.replaceAll(comments);

  Future<void> saveReactions(List<PostReaction> reactions) =>
      _reactions.replaceAll(reactions);
}

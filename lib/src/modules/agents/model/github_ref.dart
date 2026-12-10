/// Un PR o issue de GitHub nombrado por su URL: dueño, repo, tipo y número.
class GithubRef {
  const GithubRef({
    required this.url,
    required this.owner,
    required this.repo,
    required this.isPullRequest,
    required this.number,
  });

  final String url;
  final String owner;
  final String repo;
  final bool isPullRequest;
  final int number;

  static final _pattern = RegExp(
    r'^https://github\.com/([\w.-]+)/([\w.-]+)/(pull|issues)/(\d+)/?$',
  );

  /// El fence con que viaja por el markdown hasta su tarjeta.
  static const fence = 'github-ref';

  /// La referencia de [url], o null si no es un PR ni un issue de GitHub.
  static GithubRef? tryParse(String url) {
    final match = _pattern.firstMatch(url.trim());
    if (match == null) return null;
    return GithubRef(
      url: url.trim(),
      owner: match.group(1) ?? '',
      repo: match.group(2) ?? '',
      isPullRequest: match.group(3) == 'pull',
      number: int.tryParse(match.group(4) ?? '') ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is GithubRef && url == other.url;

  @override
  int get hashCode => url.hashCode;
}

/// Una línea que es solo el link a un PR o issue de GitHub pasa a su tarjeta,
/// en vez de quedar como una URL suelta en el texto.
extension GithubRefFences on String {
  String withGithubRefsAsFences() {
    var inFence = false;
    return [
      for (final line in split('\n'))
        if (line.trimLeft().startsWith('```'))
          (() {
            inFence = !inFence;
            return line;
          })()
        else if (!inFence && GithubRef.tryParse(line) != null)
          '```${GithubRef.fence}\n${line.trim()}\n```'
        else
          line,
    ].join('\n');
  }
}

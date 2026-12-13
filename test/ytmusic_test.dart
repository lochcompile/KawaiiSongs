import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kawaii_songs/services/ytmusic.dart';

// Respostas de exemplo no formato do music.youtube.com (bem resumidas).

Map<String, Object> browseNav(String id, String type) => {
  'browseEndpoint': {
    'browseId': id,
    'browseEndpointContextSupportedConfigs': {
      'browseEndpointContextMusicConfig': {'pageType': 'MUSIC_PAGE_TYPE_$type'},
    },
  },
};

Map<String, Object> watchNav(String id, [String type = 'ATV']) => {
  'watchEndpoint': {
    'videoId': id,
    'watchEndpointMusicSupportedConfigs': {
      'watchEndpointMusicConfig': {'musicVideoType': 'MUSIC_VIDEO_TYPE_$type'},
    },
  },
};

Map<String, Object> run(String text, [Map<String, Object>? nav]) => {
  'text': text,
  'navigationEndpoint': ?nav,
};

const dot = {'text': ' • '};

Map<String, Object> thumb(String url) => {
  'musicThumbnailRenderer': {
    'thumbnail': {
      'thumbnails': [
        {'url': '$url=w60-h60-l90-rj', 'width': 60},
        {'url': '$url=w120-h120-l90-rj', 'width': 120},
      ],
    },
  },
};

Map<String, Object> flex(List<Map<String, Object>> runs) => {
  'musicResponsiveListItemFlexColumnRenderer': {
    'text': {'runs': runs},
  },
};

final taylor = browseNav('UCtaylor', 'ARTIST');
final lover = browseNav('MPREb_lover', 'ALBUM');

/// Uma música numa lista (busca ou artista).
Map<String, Object> songRow(
  String id,
  String title, {
  List<Map<String, Object>>? info,
  String type = 'ATV',
  bool withThumb = true,
}) => {
  'musicResponsiveListItemRenderer': {
    'thumbnail': ?(withThumb
        ? thumb('https://lh3.googleusercontent.com/$id')
        : null),
    'overlay': {
      'musicItemThumbnailOverlayRenderer': {
        'content': {
          'musicPlayButtonRenderer': {
            'playNavigationEndpoint': watchNav(id, type),
          },
        },
      },
    },
    'flexColumns': [
      flex([run(title, watchNav(id, type))]),
      flex(
        info ??
            [
              run('Taylor Swift', taylor),
              dot,
              run('Lover', lover),
              dot,
              run('3:41'),
            ],
      ),
    ],
    'playlistItemData': {'videoId': id},
  },
};

Map<String, Object> browseRow(
  String id,
  String title,
  String type,
  List<Map<String, Object>> info,
) => {
  'musicResponsiveListItemRenderer': {
    'thumbnail': thumb('https://lh3.googleusercontent.com/$id'),
    'flexColumns': [
      flex([run(title)]),
      flex(info),
    ],
    'navigationEndpoint': browseNav(id, type),
  },
};

Map<String, Object> card(
  String title,
  Map<String, Object> nav,
  List<Map<String, Object>> subtitle,
) => {
  'musicTwoRowItemRenderer': {
    'title': {
      'runs': [run(title, nav)],
    },
    'subtitle': {'runs': subtitle},
    'thumbnailRenderer': thumb('https://lh3.googleusercontent.com/card$title'),
    'navigationEndpoint': nav,
  },
};

Map<String, Object> shelf(String title, List<Object> contents) => {
  'musicShelfRenderer': {
    'title': {
      'runs': [run(title)],
    },
    'contents': contents,
  },
};

Map<String, Object> carousel(String title, List<Object> contents) => {
  'musicCarouselShelfRenderer': {
    'header': {
      'musicCarouselShelfBasicHeaderRenderer': {
        'title': {
          'runs': [run(title)],
        },
      },
    },
    'contents': contents,
  },
};

Map<String, Object> searchResponse(List<Object> sections) => {
  'contents': {
    'tabbedSearchResultsRenderer': {
      'tabs': [
        {
          'tabRenderer': {
            'content': {
              'sectionListRenderer': {'contents': sections},
            },
          },
        },
      ],
    },
  },
};

final unfiltered = searchResponse([
  {
    'musicCardShelfRenderer': {
      'title': {
        'runs': [run('Taylor Swift', taylor)],
      },
      'subtitle': {
        'runs': [run('Artista'), dot, run('120 mi de inscritos')],
      },
      'thumbnail': thumb('https://yt3.ggpht.com/taylor'),
      'contents': [
        songRow(
          'cruel',
          'Cruel Summer',
          info: [
            run('Música'),
            dot,
            run('Taylor Swift', taylor),
            dot,
            run('Lover', lover),
            dot,
            run('2:58'),
          ],
        ),
      ],
    },
  },
  shelf('Músicas', [
    songRow('antihero', 'Anti-Hero'),
    songRow('lover', 'Lover'),
  ]),
  shelf('Vídeos', [
    songRow(
      'shakeit',
      'Shake It Off (Official Video)',
      type: 'OMV',
      info: [
        run('Taylor Swift', taylor),
        dot,
        run('3,6 bi de visualizações'),
        dot,
        run('4:01'),
      ],
    ),
  ]),
  shelf('Álbuns', [
    browseRow('MPREb_lover', 'Lover', 'ALBUM', [
      run('Álbum'),
      dot,
      run('Taylor Swift', taylor),
      dot,
      run('2019'),
    ]),
  ]),
  shelf('Playlists da comunidade', [
    browseRow('VLPLswift', 'Swiftie mix', 'PLAYLIST', [
      run('Playlist'),
      dot,
      run('Fã Clube'),
      dot,
      run('1,2 mi de visualizações'),
    ]),
  ]),
  shelf('Podcasts', [
    // Episódio de podcast: não é música, fica de fora.
    songRow(
      'ep1',
      'Falando de Taylor',
      info: [
        run('Episódio'),
        dot,
        run('Podcast Pop', browseNav('MPSPpop', 'PODCAST_SHOW_DETAIL_PAGE')),
      ],
    ),
  ]),
]);

final albumResponse = {
  'contents': {
    'twoColumnBrowseResultsRenderer': {
      'tabs': [
        {
          'tabRenderer': {
            'content': {
              'sectionListRenderer': {
                'contents': [
                  {
                    'musicResponsiveHeaderRenderer': {
                      'title': {
                        'runs': [run('Lover')],
                      },
                      'subtitle': {
                        'runs': [run('Álbum'), dot, run('2019')],
                      },
                      'straplineTextOne': {
                        'runs': [run('Taylor Swift', taylor)],
                      },
                      'thumbnail': thumb(
                        'https://lh3.googleusercontent.com/lovercover',
                      ),
                    },
                  },
                ],
              },
            },
          },
        },
      ],
      'secondaryContents': {
        'sectionListRenderer': {
          'contents': [
            {
              'musicShelfRenderer': {
                'contents': [
                  for (final (id, title, len) in [
                    ('t1', 'I Forgot That You Existed', '2:51'),
                    ('t2', 'Cruel Summer', '2:58'),
                    ('t3', 'Lover', '3:41'),
                  ])
                    {
                      'musicResponsiveListItemRenderer': {
                        'flexColumns': [
                          flex([run(title, watchNav(id))]),
                          flex([]),
                        ],
                        'fixedColumns': [
                          {
                            'musicResponsiveListItemFixedColumnRenderer': {
                              'text': {
                                'runs': [run(len)],
                              },
                            },
                          },
                        ],
                        'playlistItemData': {'videoId': id},
                      },
                    },
                ],
              },
            },
            carousel('Outras versões', [
              card(
                'Lover (Live From Paris)',
                browseNav('MPREb_paris', 'ALBUM'),
                [run('Álbum'), dot, run('2020')],
              ),
            ]),
          ],
        },
      },
    },
  },
};

final artistResponse = {
  'header': {
    'musicImmersiveHeaderRenderer': {
      'title': {
        'runs': [run('Taylor Swift')],
      },
      'thumbnail': thumb('https://lh3.googleusercontent.com/taylorbig'),
    },
  },
  'contents': {
    'singleColumnBrowseResultsRenderer': {
      'tabs': [
        {
          'tabRenderer': {
            'content': {
              'sectionListRenderer': {
                'contents': [
                  shelf('Músicas', [
                    songRow(
                      'cruel',
                      'Cruel Summer',
                      info: [run('Taylor Swift', taylor)],
                    ),
                    songRow(
                      'antihero',
                      'Anti-Hero',
                      info: [run('Taylor Swift', taylor)],
                    ),
                  ]),
                  carousel('Álbuns', [
                    card('Midnights', browseNav('MPREb_mid', 'ALBUM'), [
                      run('2022'),
                    ]),
                    card('Lover', lover, [run('2019')]),
                  ]),
                  carousel('Vídeos', [
                    card('Shake It Off', watchNav('shakeit', 'OMV'), [
                      run('Taylor Swift', taylor),
                      dot,
                      run('3,6 bi de visualizações'),
                    ]),
                  ]),
                  carousel('Fãs também curtem', [
                    card('Olivia Rodrigo', browseNav('UColivia', 'ARTIST'), [
                      run('40 mi de inscritos'),
                    ]),
                  ]),
                ],
              },
            },
          },
        },
      ],
    },
  },
};

Map<String, Object> queueItem(String id, String title, [String type = 'ATV']) =>
    {
      'playlistPanelVideoRenderer': {
        'videoId': id,
        'navigationEndpoint': watchNav(id, type),
        'title': {
          'runs': [run(title)],
        },
        'longBylineText': {
          'runs': [
            run('Taylor Swift', taylor),
            dot,
            run('Lover', lover),
            dot,
            run('2019'),
          ],
        },
        'lengthText': {
          'runs': [run('3:41')],
        },
        'thumbnail': {
          'thumbnails': [
            {'url': 'https://i.ytimg.com/vi/$id/sddefault.jpg'},
          ],
        },
      },
    };

final nextResponse = {
  'contents': {
    'singleColumnMusicWatchNextResultsRenderer': {
      'tabbedRenderer': {
        'watchNextTabbedResultsRenderer': {
          'tabs': [
            {
              'tabRenderer': {
                'content': {
                  'musicQueueRenderer': {
                    'content': {
                      'playlistPanelRenderer': {
                        'contents': [
                          queueItem('seed', 'A semente'),
                          queueItem('r1', 'Paper Rings'),
                          {
                            'playlistPanelVideoWrapperRenderer': {
                              'primaryRenderer': queueItem('r2', 'Daylight'),
                            },
                          },
                          queueItem('r1', 'Paper Rings'),
                        ],
                      },
                    },
                  },
                },
              },
            },
          ],
        },
      },
    },
  },
};

void main() {
  group('busca sem filtro', () {
    final r = parseSearch(unfiltered);

    test('o melhor resultado é a artista', () {
      expect(r.top!.kind, MusicKind.artist);
      expect(r.top!.title, 'Taylor Swift');
      expect(r.top!.browseId, 'UCtaylor');
      expect(r.top!.thumbnail, contains('=w544-h544'));
    });

    test('separa músicas, clipes, álbuns e playlists', () {
      final kinds = [
        for (final s in r.sections) [for (final i in s.items) i.kind],
      ];
      expect(kinds, [
        [MusicKind.song], // dentro do cartão do melhor resultado
        [MusicKind.song, MusicKind.song],
        [MusicKind.video],
        [MusicKind.album],
        [MusicKind.playlist],
      ]);
      expect(r.sections[1].title, 'Músicas');
      expect(r.sections[3].title, 'Álbuns');
    });

    test('música vem com artista, duração e capa grande', () {
      final s = r.sections[1].items.first.song!;
      expect(s.videoId, 'antihero');
      expect(s.title, 'Anti-Hero');
      expect(s.artist, 'Taylor Swift');
      expect(s.duration, const Duration(minutes: 3, seconds: 41));
      expect(s.thumbnail, endsWith('=w544-h544-l90-rj'));
      expect(r.sections[1].items.first.subtitle, 'Taylor Swift • Lover • 3:41');
    });

    test('tira a etiqueta "Música" do começo', () {
      final it = r.sections[0].items.single;
      expect(it.song!.artist, 'Taylor Swift');
      expect(it.subtitle, 'Taylor Swift • Lover • 2:58');
    });

    test('álbum e playlist abrem pelo browseId', () {
      final album = r.sections[3].items.single;
      expect(album.browseId, 'MPREb_lover');
      expect(album.subtitle, 'Taylor Swift • 2019');
      expect(album.song, isNull);
      expect(r.sections[4].items.single.browseId, 'VLPLswift');
    });
  });

  test('busca em linhas soltas: junta as vizinhas do mesmo tipo', () {
    Map<String, Object> loose(Map<String, Object> row) => {
      'itemSectionRenderer': {
        'contents': [row],
      },
    };
    final r = parseSearch({
      'contents': {
        'sectionListRenderer': {
          'contents': [
            loose(
              songRow(
                'blank',
                'Blank Space',
                type: 'UGC',
                info: [
                  run('Vídeo'),
                  dot,
                  run('Taylor Swift', taylor),
                  dot,
                  run('3,8 bi de visualizações'),
                ],
              ),
            ),
            loose(
              songRow(
                'style',
                'Style',
                type: 'UGC',
                info: [run('Vídeo'), dot, run('Taylor Swift', taylor)],
              ),
            ),
            loose(
              browseRow('UCsabrina', 'Sabrina Carpenter', 'ARTIST', [
                run('Artista'),
                dot,
                run('154 mi ouvintes mensais'),
              ]),
            ),
            {
              'itemSectionRenderer': {
                'contents': [
                  {
                    'messageRenderer': {
                      'text': {
                        'runs': [run('Nenhum resultado')],
                      },
                    },
                  },
                ],
              },
            },
          ],
        },
      },
    });
    expect(r.sections.map((s) => s.title), ['', '']);
    expect(r.sections[0].items.map((i) => i.title), ['Blank Space', 'Style']);
    expect(r.sections[0].items.first.kind, MusicKind.video);
    expect(r.sections[0].items.first.subtitle, startsWith('Taylor Swift'));
    expect(r.sections[1].items.single.kind, MusicKind.artist);
    expect(r.sections[1].items.single.subtitle, '154 mi ouvintes mensais');
  });

  test('playlist: artista e álbum em colunas separadas', () {
    final row = <String, Object>{
      'flexColumns': [
        flex([run('22 (Taylor\'s Version)')]),
        flex([run('Taylor Swift')]),
        flex([run('Red (Taylor\'s Version)')]),
      ],
      'fixedColumns': [
        {
          'musicResponsiveListItemFixedColumnRenderer': {
            'text': {
              'runs': [run('3:51')],
            },
          },
        },
      ],
      'playlistItemData': {'videoId': 'red22'},
    };
    final s = parseListItem(row)!.song!;
    expect(s.artist, 'Taylor Swift');
    expect(s.duration, const Duration(minutes: 3, seconds: 51));
    expect(
      parseListItem(row)!.subtitle,
      'Taylor Swift • Red (Taylor\'s Version)',
    );
  });

  test('página de álbum: faixas com o artista e a capa do álbum', () {
    final page = parsePage(albumResponse);
    expect(page.title, 'Lover');
    expect(page.subtitle, 'Taylor Swift • 2019');
    expect(page.thumbnail, contains('lovercover=w544-h544'));
    expect(page.songs.map((s) => s.title), [
      'I Forgot That You Existed',
      'Cruel Summer',
      'Lover',
    ]);
    expect(page.songs.every((s) => s.artist == 'Taylor Swift'), isTrue);
    expect(page.songs.first.thumbnail, page.thumbnail);
    expect(page.songs.first.duration, const Duration(minutes: 2, seconds: 51));
    expect(page.sections.single.title, 'Outras versões');
    expect(page.sections.single.items.single.kind, MusicKind.album);
  });

  test('página de artista: mais tocadas, álbuns, clipes e parecidos', () {
    final page = parsePage(artistResponse);
    expect(page.title, 'Taylor Swift');
    expect(page.songs.map((s) => s.videoId), ['cruel', 'antihero']);
    expect(page.sections.map((s) => s.title), [
      'Álbuns',
      'Vídeos',
      'Fãs também curtem',
    ]);
    expect(page.sections[0].items.map((i) => i.browseId), [
      'MPREb_mid',
      'MPREb_lover',
    ]);
    final video = page.sections[1].items.single;
    expect(video.kind, MusicKind.video);
    expect(video.song!.artist, 'Taylor Swift');
    expect(page.sections[2].items.single.kind, MusicKind.artist);
  });

  test('rádio: a fila sem repetir', () {
    final q = parseQueue(nextResponse);
    expect(q.map((s) => s.videoId), ['seed', 'r1', 'r2']);
    expect(q[1].artist, 'Taylor Swift');
    expect(q[1].duration, const Duration(minutes: 3, seconds: 41));
  });

  group('áudio e clipe', () {
    Map<String, Object> wrapped(Map<String, Object> primary, Object other) => {
      'contents': [
        {
          'playlistPanelVideoWrapperRenderer': {
            'primaryRenderer': primary,
            'counterpart': [
              {'counterpartRenderer': other},
            ],
          },
        },
      ],
    };

    test('clipe com a versão em áudio ao lado', () {
      final json = wrapped(
        queueItem('clip', 'Anti-Hero (Official Video)', 'OMV'),
        queueItem('audio', 'Anti-Hero'),
      );
      final v = parseVersions(json, 'clip')!;
      expect(v.hasBoth, isTrue);
      expect(v.audio!.videoId, 'audio');
      expect(v.video!.videoId, 'clip');
      expect(v.isVideo(v.video!), isTrue);
      expect(v.isVideo(v.audio!), isFalse);
      // o par é o mesmo começando pelo áudio
      expect(parseVersions(json, 'audio')!.video!.videoId, 'clip');
    });

    test('música sem par e música que não está na fila', () {
      final single = {
        'contents': [queueItem('só', 'Sozinha')],
      };
      final v = parseVersions(single, 'só')!;
      expect(v.audio!.videoId, 'só');
      expect(v.hasBoth, isFalse);
      expect(parseVersions(single, 'outra'), isNull);
    });

    test('o rádio não mistura o par (só a principal entra na fila)', () {
      final q = parseQueue(
        wrapped(queueItem('a', 'A'), queueItem('a-clip', 'A', 'OMV')),
      );
      expect(q.map((s) => s.videoId), ['a']);
    });
  });

  test('durações e miniaturas', () {
    expect(
      parseDuration('1:02:03'),
      const Duration(hours: 1, minutes: 2, seconds: 3),
    );
    expect(parseDuration('2019'), isNull);
    expect(
      bigThumbnail([
        {'url': '//i.ytimg.com/vi/x/hq.jpg'},
      ]),
      'https://i.ytimg.com/vi/x/hq.jpg',
    );
    expect(bigThumbnail(null), isNull);
  });

  group('YtMusicApi', () {
    late List<http.Request> sent;
    late Map<String, Object> reply;
    late YtMusicApi api;

    setUp(() {
      sent = [];
      reply = unfiltered;
      api = YtMusicApi(
        client: MockClient((req) async {
          sent.add(req);
          return http.Response.bytes(
            utf8.encode(jsonEncode(reply)),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        hl: 'ja',
      );
    });

    test('pergunta como o site do YouTube Music', () async {
      final songs = await api.searchSongs('Taylor Swift');
      final req = sent.single;
      expect(
        req.url.toString(),
        startsWith('https://music.youtube.com/youtubei/v1/search'),
      );
      expect(req.headers['X-YouTube-Client-Name'], '67');
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['query'], 'Taylor Swift');
      expect(body['params'], MusicFilter.songs.params);
      expect(body['context']['client']['clientName'], 'WEB_REMIX');
      expect(body['context']['client']['hl'], 'ja');
      // Só as músicas (o clipe fica de fora).
      expect(songs.map((s) => s.videoId), ['cruel', 'antihero', 'lover']);
    });

    test('sem filtro não manda params', () async {
      await api.search('Taylor Swift');
      final body = jsonDecode(sent.single.body) as Map<String, dynamic>;
      expect(body.containsKey('params'), isFalse);
    });

    test('abre páginas e o rádio', () async {
      reply = albumResponse;
      final page = await api.browse('MPREb_lover');
      expect(page.songs, hasLength(3));
      expect(jsonDecode(sent.last.body)['browseId'], 'MPREb_lover');

      reply = nextResponse;
      final radio = await api.radio('seed');
      expect(radio.map((s) => s.videoId), ['r1', 'r2']);
      final body = jsonDecode(sent.last.body) as Map<String, dynamic>;
      expect(body['playlistId'], 'RDAMVMseed');
    });

    test('álbum sem faixas: abre a playlist do álbum', () async {
      final empty = {
        'microformat': {
          'microformatDataRenderer': {'noindex': true},
        },
      };
      final replies = [empty, albumResponse];
      final api2 = YtMusicApi(
        client: MockClient((req) async {
          sent.add(req);
          return http.Response.bytes(
            utf8.encode(jsonEncode(replies.removeAt(0))),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final page = await api2.browse('MPREb_folk', playlistId: 'OLAK5uy_folk');
      expect(page.songs, hasLength(3));
      expect(page.title, 'Lover');
      expect(
        [for (final r in sent) jsonDecode(r.body)['browseId']],
        ['MPREb_folk', 'VLOLAK5uy_folk'],
      );
    });

    test('a playlist do álbum vem do botão de tocar do cartão', () {
      final it = parseCard({
        'title': {
          'runs': [run('folklore')],
        },
        'navigationEndpoint': browseNav('MPREb_folk', 'ALBUM'),
        'thumbnailOverlay': {
          'musicItemThumbnailOverlayRenderer': {
            'content': {
              'musicPlayButtonRenderer': {
                'playNavigationEndpoint': {
                  'watchPlaylistEndpoint': {'playlistId': 'OLAK5uy_folk'},
                },
              },
            },
          },
        },
      })!;
      expect(it.kind, MusicKind.album);
      expect(it.playlistId, 'OLAK5uy_folk');
      expect(
        albumPlaylistId({
          'x': [
            {'audioPlaylistId': 'OLAK5uy_y'},
          ],
        }),
        'OLAK5uy_y',
      );
    });

    test('erro do servidor vira exceção', () async {
      final bad = YtMusicApi(
        client: MockClient((_) async => http.Response('nope', 403)),
      );
      expect(bad.search('x'), throwsA(isA<YtMusicException>()));
    });
  });
}

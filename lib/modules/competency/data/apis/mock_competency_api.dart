import 'package:dio/dio.dart';

import 'i_competency_api.dart';

/// Mock of the competency profile API. The shape follows
/// AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 11.
///
/// The doc sample only shows the status "strength". The statuses
/// "developing" and "not_assessed", the null score of an unassessed area and
/// the plain-string development_areas items are MY GUESSES, until Theebiga
/// confirms them.
///
/// Set MockCompetencyApi.showEmpty = true to see the "nothing assessed yet"
/// case (the server answers with an empty list).
class MockCompetencyApi implements ICompetencyApi {
  static bool showEmpty = false;

  @override
  Future<Response> getProfile() async {
    await Future.delayed(const Duration(milliseconds: 350));

    final data = showEmpty
        ? <Map<String, dynamic>>[]
        : [
            {
              'course': {
                'id': 1,
                'name':
                    'Level 1 Certificate in Aircraft Load Control Fundamentals',
                'slug': 'aircraft-load-control-level-1',
              },
              'overall_score': 80,
              'assessed_areas': 3,
              'total_areas': 4,
              'strengths': ['Role Awareness', 'Human Factors'],
              'development_areas': ['Mass & Balance Concepts'],
              'areas': [
                {
                  'area': 'Role Awareness',
                  'description':
                      'Understanding of load control purpose and interfaces',
                  'score': 100,
                  'status': 'strength',
                  'evidence_count': 2,
                },
                {
                  'area': 'Mass & Balance Concepts',
                  'description':
                      'Conceptual understanding of why mass and distribution matter',
                  'score': 55,
                  'status': 'developing',
                  'evidence_count': 4,
                },
                {
                  'area': 'Human Factors',
                  'description': 'Communication, checking and error awareness',
                  'score': 85,
                  'status': 'strength',
                  'evidence_count': 3,
                },
                {
                  'area': 'Documentation',
                  'description': 'Accuracy of load documents and records',
                  'score': null,
                  'status': 'not_assessed',
                  'evidence_count': 0,
                },
              ],
            },
          ];

    return Response(
      requestOptions: RequestOptions(path: '/me/competency-profile'),
      statusCode: 200,
      data: {
        'success': true,
        'count': data.length,
        'data': data,
      },
    );
  }
}
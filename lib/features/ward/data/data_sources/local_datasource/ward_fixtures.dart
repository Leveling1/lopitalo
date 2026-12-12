import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';

/// Plan des lits fictif, pour l'affichage hors ligne.
abstract final class WardFixtures {
  static WardBed _p(
    String bed,
    String patient,
    String priority,
    PriorityTone tone,
    String diagnosis,
    String day, [
    String? late,
  ]) => WardBed(
    bed: bed,
    room: 'Salle ${bed[0]}',
    patient: patient,
    priority: priority,
    tone: tone,
    diagnosis: diagnosis,
    day: day,
    late: late,
  );

  static const _std = PriorityTone.standard;

  static final data = WardPlan(
    service: 'Chirurgie',
    patientCount: 18,
    freeCount: 6,
    filters: const [
      ('Tous', 18),
      ('Prioritaires', 1),
      ('À surveiller', 2),
      ('Libres', 6),
    ],
    rooms: [
      WardRoom(
        name: 'Salle A',
        occupancy: '5 sur 6',
        summary: '6 lits · A1 à A6',
        beds: [
          _p(
            'A1',
            'Tshibola Anne',
            'Standard',
            _std,
            'Brûlure de la main',
            'J+2',
          ),
          const WardBed.free('A2', 'Salle A'),
          _p(
            'A3',
            'Mbala Kevin',
            'Prioritaire',
            PriorityTone.urgent,
            'Appendicite opérée',
            'J+1',
            '4 h 10',
          ),
          _p(
            'A4',
            'Nzuzi Emmanuel',
            'À surveiller',
            PriorityTone.watch,
            'Fracture du tibia',
            'J+5',
          ),
          _p(
            'A5',
            'Kasongo Daniel',
            'Standard',
            _std,
            'Hernie inguinale',
            'J+3',
          ),
          _p('A6', 'Lunda Pierre', 'Standard', _std, 'Abcès fessier', 'J+1'),
        ],
      ),
      WardRoom(
        name: 'Salle B',
        occupancy: '3 sur 4',
        summary: '4 lits · B1 à B4',
        beds: [
          _p(
            'B1',
            'Makiese Clarisse',
            'Standard',
            _std,
            'Plaie de la jambe',
            'J+4',
          ),
          _p(
            'B2',
            'Nsimba Jeanne',
            'À surveiller',
            PriorityTone.watch,
            'Occlusion intestinale',
            'J+2',
          ),
          const WardBed.free('B3', 'Salle B'),
          _p('B4', 'Kabedi Rose', 'Standard', _std, 'Cholécystite', 'J+6'),
        ],
      ),
      WardRoom(
        name: 'Salle C',
        occupancy: '2 sur 4 · C2 indisponible',
        summary: '4 lits · C1 à C4 · C2 indisponible',
        beds: [
          const WardBed.free('C1', 'Salle C'),
          const WardBed(
            bed: 'C2',
            room: 'Salle C',
            state: BedState.unavailable,
            note: 'Nettoyage',
          ),
          _p(
            'C3',
            'Ngalula Odette',
            'Standard',
            _std,
            'Paludisme grave',
            'J+2',
          ),
          const WardBed.free('C4', 'Salle C'),
        ],
      ),
    ],
    selected: const BedDetail(
      bed: 'A3',
      patient: 'Mbala Kevin',
      priority: 'Prioritaire',
      tone: PriorityTone.urgent,
      identity: '34 ans · homme · Appendicite opérée',
      stay: 'Appendicite opérée · J+1',
      alarm: 'Non vu depuis 4 h 10',
      alarmDetail: 'Alarme à 2 h pour ce niveau',
      alarmDetailShort: 'Alarme à 2 h',
      facts: [
        ('Admission', '11/01 · J+1', true),
        ('Sortie prévue', '15/01', true),
        ('Médecin', 'Dr Kalala M.', false),
      ],
      lastReading: '38,6 °C',
      lastReadingTime: 'à 14:05',
    ),
    transferPatient: 'Mbala Kevin',
    transferFrom: 'A3',
    transferBeds: const [
      WardBed.free('A2', 'Salle A'),
      WardBed.free('B3', 'Salle B'),
      WardBed.free('C1', 'Salle C'),
      WardBed.free('C4', 'Salle C'),
    ],
    transferTo: 'B3',
    transferReasons: const ['Rapprocher du poste', 'Isolement', 'Autre'],
    newRoom: const WardRoom(
      name: 'Salle D',
      occupancy: '',
      beds: [
        WardBed.free('D1', 'Salle D'),
        WardBed.free('D2', 'Salle D'),
        WardBed.free('D3', 'Salle D'),
        WardBed.free('D4', 'Salle D'),
      ],
    ),
  );
}

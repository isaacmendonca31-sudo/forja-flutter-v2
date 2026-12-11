// Gerado a partir de js/data/plan.js do PWA.
import '../models/models.dart';

/// Cópia nova (editável) da ficha padrão. weekday: 1 = segunda … 5 = sexta.
Plan buildDefaultPlan() => Plan(
  days: [
    PlanDay(
      id: 'seg',
      weekday: 1,
      name: 'Segunda',
      title: 'Peito + Costas A',
      items: [
        PlanItem(id: 'seg-1', exerciseId: 'supino-reto-barra', sets: 3, repMin: 6, repMax: 10),
        PlanItem(id: 'seg-2', exerciseId: 'puxada-frente', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'seg-3', exerciseId: 'supino-inclinado-barra', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'seg-4', exerciseId: 'remada-baixa', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'seg-5', exerciseId: 'voador', sets: 2, repMin: 12, repMax: 15),
        PlanItem(id: 'seg-6', exerciseId: 'puxada-neutra', sets: 2, repMin: 10, repMax: 12),
      ],
    ),
    PlanDay(
      id: 'ter',
      weekday: 2,
      name: 'Terça',
      title: 'Braços + Ombros A',
      items: [
        PlanItem(id: 'ter-1', exerciseId: 'desenvolvimento-barra', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'ter-2', exerciseId: 'elevacao-lateral', sets: 3, repMin: 12, repMax: 15),
        PlanItem(id: 'ter-3', exerciseId: 'rosca-direta-barra', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'ter-4', exerciseId: 'rosca-scott', sets: 3, repMin: 10, repMax: 12),
        PlanItem(id: 'ter-5', exerciseId: 'triceps-corda', sets: 3, repMin: 10, repMax: 12),
        PlanItem(id: 'ter-6', exerciseId: 'triceps-testa-ez', sets: 3, repMin: 10, repMax: 12),
        PlanItem(id: 'ter-7', exerciseId: 'face-pull', sets: 2, repMin: 12, repMax: 15),
      ],
    ),
    PlanDay(
      id: 'qua',
      weekday: 3,
      name: 'Quarta',
      title: 'Pernas',
      items: [
        PlanItem(id: 'qua-1', exerciseId: 'mesa-flexora', sets: 3, repMin: 10, repMax: 15),
        PlanItem(id: 'qua-2', exerciseId: 'stiff-barra', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'qua-3', exerciseId: 'cadeira-flexora', sets: 2, repMin: 10, repMax: 15),
        PlanItem(id: 'qua-4', exerciseId: 'leg-press-45', sets: 2, repMin: 10, repMax: 15, note: 'Marcado com * na ficha original'),
        PlanItem(id: 'qua-5', exerciseId: 'cadeira-extensora', sets: 2, repMin: 12, repMax: 15, note: 'Marcado com * na ficha original'),
        PlanItem(id: 'qua-6', exerciseId: 'panturrilha-maquina', sets: 3, repMin: 12, repMax: 20),
      ],
    ),
    PlanDay(
      id: 'qui',
      weekday: 4,
      name: 'Quinta',
      title: 'Peito + Costas B',
      items: [
        PlanItem(id: 'qui-1', exerciseId: 'supino-reto-maquina', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'qui-2', exerciseId: 'puxada-neutra', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'qui-3', exerciseId: 'supino-inclinado-barra', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'qui-4', exerciseId: 'remada-baixa', sets: 3, repMin: 10, repMax: 12),
        PlanItem(id: 'qui-5', exerciseId: 'voador', sets: 2, repMin: 12, repMax: 15),
        PlanItem(id: 'qui-6', exerciseId: 'pulldown-bracos-estendidos', sets: 2, repMin: 12, repMax: 15),
      ],
    ),
    PlanDay(
      id: 'sex',
      weekday: 5,
      name: 'Sexta',
      title: 'Braços + Ombros B',
      items: [
        PlanItem(id: 'sex-1', exerciseId: 'desenvolvimento-barra', sets: 3, repMin: 8, repMax: 12),
        PlanItem(id: 'sex-2', exerciseId: 'elevacao-lateral', sets: 3, repMin: 12, repMax: 15),
        PlanItem(id: 'sex-3', exerciseId: 'face-pull', sets: 2, repMin: 12, repMax: 15),
        PlanItem(id: 'sex-4', exerciseId: 'rosca-martelo', sets: 3, repMin: 10, repMax: 12),
        PlanItem(id: 'sex-5', exerciseId: 'rosca-direta-barra', sets: 2, repMin: 10, repMax: 12),
        PlanItem(id: 'sex-6', exerciseId: 'triceps-frances-polia', sets: 3, repMin: 10, repMax: 15),
        PlanItem(id: 'sex-7', exerciseId: 'triceps-barra-polia', sets: 3, repMin: 10, repMax: 12),
      ],
    ),
  ],
);

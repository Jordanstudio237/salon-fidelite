import 'package:material_ui/material_ui.dart';

import '../data/mock_catalog.dart';
import '../models/loyalty_models.dart';
import '../state/loyalty_controller.dart';
import '../theme/app_theme.dart';

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({
    super.key,
    required this.controller,
    required this.onOpenBooking,
  });

  final LoyaltyController controller;
  final VoidCallback onOpenBooking;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rendez-vous'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: onOpenBooking,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Réserver'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text(
            'À venir',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (state.appointments.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 32,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Aucun rendez-vous à venir',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Réservez en quelques secondes pour bloquer votre créneau préféré.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: onOpenBooking,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Prendre rendez-vous'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...state.appointments.map(
              (appointment) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appointment.serviceName,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    formatFrenchDateTime(appointment.dateTime),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.espresso,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Avec ${appointment.stylistName} • ${appointment.durationMinutes} min • ${appointment.priceEur} €',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.goldSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '+${appointment.pointsToEarn} pts',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.espresso,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () async {
                                await controller
                                    .cancelAppointment(appointment.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Rendez-vous annulé.'),
                                    ),
                                  );
                                }
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                              child: const Text('Annuler'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 22),
          const Text(
            'Historique des visites',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...state.visits.map(
            (visit) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              visit.serviceName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          Text(
                            '+${visit.pointsEarned} pts',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.sage,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatFrenchDate(visit.date)} • ${visit.stylistName} • ${visit.priceEur} €',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (visit.note.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceWarm,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Note coiffeur : ${visit.note}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.espressoLight,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showBookingSheet(
  BuildContext context,
  LoyaltyController controller,
) async {
  var selectedService = MockCatalog.services.first;
  var selectedStylist = MockCatalog.stylists.first;
  var selectedDayOffset = 3;
  var selectedHour = 10;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final now = DateTime.now();
          final dateTime = DateTime(
            now.year,
            now.month,
            now.day + selectedDayOffset,
            selectedHour,
            0,
          );

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              6,
              20,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Prendre rendez-vous',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Prestation',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<HairService>(
                    initialValue: selectedService,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    items: MockCatalog.services
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(
                              '${s.name} (${s.priceEur} €)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => selectedService = value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Coiffeur',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: MockCatalog.stylists.map((stylist) {
                      final selected = stylist.id == selectedStylist.id;
                      return ChoiceChip(
                        label: Text(stylist.name.split(' ').first),
                        selected: selected,
                        selectedColor: AppColors.goldSoft,
                        onSelected: (_) {
                          setModalState(() => selectedStylist = stylist);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Jour',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [1, 3, 5, 7, 10].map((offset) {
                      final date = DateTime(now.year, now.month, now.day + offset);
                      final selected = selectedDayOffset == offset;
                      return ChoiceChip(
                        label: Text(
                          '${date.day}/${date.month.toString().padLeft(2, '0')}',
                        ),
                        selected: selected,
                        selectedColor: AppColors.goldSoft,
                        onSelected: (_) {
                          setModalState(() => selectedDayOffset = offset);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Heure',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [9, 10, 14, 16, 17].map((hour) {
                      final selected = selectedHour == hour;
                      return ChoiceChip(
                        label: Text('${hour}h00'),
                        selected: selected,
                        selectedColor: AppColors.goldSoft,
                        onSelected: (_) {
                          setModalState(() => selectedHour = hour);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        await controller.bookAppointment(
                          service: selectedService,
                          stylist: selectedStylist,
                          dateTime: dateTime,
                        );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'RDV confirmé le ${formatFrenchDateTime(dateTime)} (+${selectedService.pointsEarned} pts).',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(
                        'Confirmer (+${selectedService.pointsEarned} pts)',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

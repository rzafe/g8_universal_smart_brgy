import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/account_pending_dialog.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/identity_gate.dart';
import '../cubit/dashboard_cubit.dart';
import '../cubit/dashboard_state.dart';
import '../widgets/apply_id_card.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/document_card.dart';
import '../widgets/verify_identity_banner.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  void _openComingSoon(BuildContext context, String title) {
    context.push(RoutePaths.comingSoon, extra: {'title': title});
  }

  void _openDocument(BuildContext context, String id, String label) {
    switch (id) {
      case 'barangay_clearance':
        context.push(RoutePaths.clearance);
        break;
      case 'certificate_of_residency':
        context.push(RoutePaths.certificateResidency);
        break;
      case 'certificate_of_indigency':
        context.push(RoutePaths.certificateIndigency);
        break;
      case 'barangay_certification':
        context.push(RoutePaths.barangayCertification);
        break;
      default:
        _openComingSoon(context, label);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Login is a root screen — swallow the phone/system back button so it
      // can't pop out of the app or back into a stale route.
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.white,
        endDrawer: BlocBuilder<DashboardCubit, DashboardState>(
          builder: (context, state) => AppDrawer(
            userName: state.userName,
            currentRoute: RoutePaths.dashboard,
          ),
        ),
        body: SafeArea(
          child: BlocBuilder<DashboardCubit, DashboardState>(
            builder: (context, state) {
              if (state.status != DashboardStatus.loaded) {
                return const Center(child: CircularProgressIndicator());
              }
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      userName: state.userName,
                      onMenuTap: () => Scaffold.of(context).openEndDrawer(),
                    ),
                    // SizedBox(height: 24.h),
                    // _sectionTitle('Updates'),
                    // SizedBox(height: 12.h),
                    // UpdatesCarousel(updates: state.updates),
                    SizedBox(height: 24.h),
                    // Verified residents see no banner. Pending residents see a
                    // calmer "Under Review" banner that explains the pending
                    // state; everyone else gets the "Verify Now" CTA into KYC.
                    if (!state.isVerified) ...[
                      VerifyIdentityBanner(
                        isPending: state.isPending,
                        onTap: () async {
                          if (state.isPending) {
                            await showAccountPendingDialog(context);
                            return;
                          }
                          // Reload once the KYC flow pops back so the dashboard
                          // reflects the just-submitted verification.
                          await context.push(RoutePaths.kyc);
                          if (context.mounted) {
                            context.read<DashboardCubit>().loadDashboard();
                          }
                        },
                      ),
                      SizedBox(height: 24.h),
                    ],
                    _sectionTitle('Request Document'),
                    SizedBox(height: 12.h),
                    _documentGrid(context, state),
                    SizedBox(height: 20.h),
                    ApplyIdCard(
                      onTap: () async {
                        // Gate behind identity verification — Barangay ID
                        // applications require a verified resident.
                        if (!await ensureIdentityVerified(
                            context, state.verificationStatus)) {
                          return;
                        }
                        if (context.mounted) {
                          context.push(RoutePaths.barangayId);
                        }
                      },
                    ),
                  ],
                ).animate().fadeIn(duration: 350.ms).slideY(
                      begin: 0.04,
                      end: 0,
                      duration: 350.ms,
                      curve: Curves.easeOut,
                    ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w600),
    );
  }

  Widget _documentGrid(BuildContext context, DashboardState state) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 14.w,
      crossAxisSpacing: 14.w,
      childAspectRatio: 1.4,
      children: [
        for (final doc in state.documents)
          DocumentCard(
            document: doc,
            onTap: () async {
              // Gate behind identity verification — document requests require
              // a verified resident.
              if (!await ensureIdentityVerified(
                  context, state.verificationStatus)) {
                return;
              }
              if (context.mounted) {
                _openDocument(context, doc.id, doc.label);
              }
            },
          ),
      ],
    );
  }
}

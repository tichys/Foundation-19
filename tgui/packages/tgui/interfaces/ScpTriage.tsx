import { useBackend } from '../backend';
import { Box, Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type TriageCase = {
  patient_id: string;
  patient_name: string;
  patient_job: string;
  condition: string;
  condition_label: string;
  severity: number;
  source: string;
  reporter: string;
  area: string;
  priority: number;
  priority_name: string;
  diagnosed: boolean;
  diagnosis: string;
  treatment_type: string;
  assigned_doctor: string;
  status: number;
  status_name: string;
};

type NearbyPatient = {
  ref: string;
  name: string;
  job: string;
  brute: number;
  fire: number;
  tox: number;
  sanity: number;
};

type PsychEvaluation = {
  eval_id: string;
  patient_name: string;
  patient_job: string;
  evaluator_name: string;
  eval_type: string;
  status: number;
  findings: string;
  recommendations: string;
  amnestic_recommended: string;
  sanity_score: number;
  exposure_text: string;
  trauma_flags: string;
};

type ExposureRecord = {
  record_id: string;
  person_name: string;
  person_job: string;
  scp_encountered: string;
  exposure_type: string;
  symptoms: string;
  treated: boolean;
  treatment: string;
};

type DoctorStats = {
  total_triaged: number;
  total_treated: number;
  total_decontaminations: number;
  total_quarantines: number;
  total_counseling: number;
  total_research: number;
};

type TriageData = {
  PC_device_theme?: string;
  has_access: boolean;
  queue: TriageCase[];
  active_cases: TriageCase[];
  quarantine_list: TriageCase[];
  treatment_log: TriageCase[];
  evaluations: PsychEvaluation[];
  exposure_records: ExposureRecord[];
  nearby_patients: NearbyPatient[];
  doctor_stats: DoctorStats | null;
  pending_count: number;
  active_count: number;
  quarantine_count: number;
  total_patients_reported: number;
  total_patients_triaged: number;
  total_patients_treated: number;
  total_decontaminations: number;
  total_quarantines: number;
  total_research_contributions: number;
  pending_evals: number;
  completed_evals: number;
  amnestics_recommended: number;
  counseling_sessions: number;
};

const priorities = [
  { value: 1, label: 'Low' },
  { value: 2, label: 'Med' },
  { value: 3, label: 'High' },
  { value: 4, label: 'Crit' },
  { value: 5, label: 'Immediate' },
];

const treatments = [
  { value: 'standard', label: 'Standard' },
  { value: 'surgery', label: 'Surgery' },
  { value: 'decontamination', label: 'Decon' },
  { value: 'psychological', label: 'Psych' },
];

export const ScpTriage = (props, context) => {
  const { act, data } = useBackend<TriageData>(context);
  const {
    PC_device_theme,
    has_access,
    queue = [],
    active_cases = [],
    quarantine_list = [],
    treatment_log = [],
    evaluations = [],
    exposure_records = [],
    nearby_patients = [],
    doctor_stats,
  } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={700} height={680}>
      <NtosWindow.Content scrollable>
        {!has_access ? (
          <Section title="Access Denied">
            <Box color="bad">Medical access is required to use the triage system.</Box>
          </Section>
        ) : null}
        <Section title="Medical Triage Overview">
          <LabeledList>
            <LabeledList.Item label="Awaiting Triage">{data.pending_count || 0}</LabeledList.Item>
            <LabeledList.Item label="Active Cases">{data.active_count || 0}</LabeledList.Item>
            <LabeledList.Item label="Quarantined">{data.quarantine_count || 0}</LabeledList.Item>
            <LabeledList.Item label="Reported / Triaged / Treated">
              {data.total_patients_reported || 0} / {data.total_patients_triaged || 0} /{' '}
              {data.total_patients_treated || 0}
            </LabeledList.Item>
            <LabeledList.Item label="Decontaminations / Quarantines">
              {data.total_decontaminations || 0} / {data.total_quarantines || 0}
            </LabeledList.Item>
            <LabeledList.Item label="Research Contributions">
              {data.total_research_contributions || 0}
            </LabeledList.Item>
            <LabeledList.Item label="Psych Evaluations (Pending / Done)">
              {data.pending_evals || 0} / {data.completed_evals || 0}
            </LabeledList.Item>
            <LabeledList.Item label="Counseling Sessions">
              {data.counseling_sessions || 0}
            </LabeledList.Item>
          </LabeledList>
        </Section>
        {doctor_stats ? (
          <Section title="Your Medical Statistics">
            <LabeledList>
              <LabeledList.Item label="Triaged">{doctor_stats.total_triaged}</LabeledList.Item>
              <LabeledList.Item label="Treated">{doctor_stats.total_treated}</LabeledList.Item>
              <LabeledList.Item label="Decontaminations">
                {doctor_stats.total_decontaminations}
              </LabeledList.Item>
              <LabeledList.Item label="Quarantines">{doctor_stats.total_quarantines}</LabeledList.Item>
              <LabeledList.Item label="Counseling">{doctor_stats.total_counseling}</LabeledList.Item>
              <LabeledList.Item label="Research Points">
                {doctor_stats.total_research}
              </LabeledList.Item>
            </LabeledList>
          </Section>
        ) : null}
        <Section title="Nearby Patients">
          {nearby_patients.length === 0 ? (
            <LabeledList.Item label="None">No nearby patients detected.</LabeledList.Item>
          ) : (
            <LabeledList>
              {nearby_patients.map((p) => (
                <LabeledList.Item key={p.ref} label={p.name}>
                  {p.job} - Brute {p.brute}, Fire {p.fire}, Tox {p.tox}, Sanity {p.sanity}
                  <Box mt={0.5}>
                    <Button
                      content="Report Physical"
                      onClick={() =>
                        act('report_patient', {
                          target_ref: p.ref,
                          condition: 'physical_trauma',
                          severity: 3,
                          source: 'Medical staff report',
                        })
                      }
                    />
                    <Button
                      content="Report Biohazard"
                      ml={0.5}
                      onClick={() =>
                        act('report_patient', {
                          target_ref: p.ref,
                          condition: 'biohazard',
                          severity: 4,
                          source: 'Medical staff report',
                        })
                      }
                    />
                    <Button
                      content="Report Anomalous"
                      ml={0.5}
                      onClick={() =>
                        act('report_patient', {
                          target_ref: p.ref,
                          condition: 'scp_exposure',
                          severity: 4,
                          source: 'Medical staff report',
                        })
                      }
                    />
                    <Button
                      content="Start Eval"
                      ml={0.5}
                      onClick={() =>
                        act('start_evaluation', { target_ref: p.ref, eval_type: 'Routine' })
                      }
                    />
                    <Button
                      content="Counseling"
                      ml={0.5}
                      onClick={() => act('conduct_counseling', { target_ref: p.ref })}
                    />
                    <Button
                      content="Record Memetic Exposure"
                      ml={0.5}
                      onClick={() =>
                        act('record_exposure', {
                          target_ref: p.ref,
                          scp_name: 'Unknown',
                          exposure_type: 'memetic',
                          symptoms: 'Reported by medical staff',
                        })
                      }
                    />
                  </Box>
                </LabeledList.Item>
              ))}
            </LabeledList>
          )}
        </Section>
        <Section title="Triage Queue">
          {queue.length === 0 ? (
            <LabeledList.Item label="None">No patients awaiting triage.</LabeledList.Item>
          ) : (
            <LabeledList>
              {queue.map((c) => (
                <LabeledList.Item key={c.patient_id} label={c.patient_name}>
                  {c.condition_label} (severity {c.severity}, {c.area})
                  <Box mt={0.5}>
                    {priorities.map((pr) => (
                      <Button
                        key={pr.value}
                        content={pr.label}
                        ml={0.5}
                        onClick={() =>
                          act('triage_patient', {
                            patient_id: c.patient_id,
                            priority: pr.value,
                          })
                        }
                      />
                    ))}
                  </Box>
                </LabeledList.Item>
              ))}
            </LabeledList>
          )}
        </Section>
        <Section title="Active Cases">
          {active_cases.length === 0 ? (
            <LabeledList.Item label="None">No active cases.</LabeledList.Item>
          ) : (
            <LabeledList>
              {active_cases.map((c) => (
                <LabeledList.Item key={c.patient_id} label={c.patient_name}>
                  {c.condition_label} | priority {c.priority_name} | doctor {c.assigned_doctor}
                  <br />
                  Diagnosis: {c.diagnosis || '(none)'} | Treatment: {c.treatment_type || '(none)'}
                  <Box mt={0.5}>
                    {treatments.map((tr) => (
                      <Button
                        key={tr.value}
                        content={'Dx ' + tr.label}
                        ml={0.5}
                        onClick={() =>
                          act('diagnose_patient', {
                            patient_id: c.patient_id,
                            diagnosis: c.condition_label,
                            treatment_type: tr.value,
                          })
                        }
                      />
                    ))}
                    <Button
                      content="Diagnose Quarantine"
                      ml={0.5}
                      onClick={() =>
                        act('diagnose_patient', {
                          patient_id: c.patient_id,
                          diagnosis: c.condition_label,
                          treatment_type: 'quarantine',
                        })
                      }
                    />
                    <Button
                      color="good"
                      content="Treat"
                      ml={0.5}
                      onClick={() => act('treat_patient', { patient_id: c.patient_id })}
                    />
                    <Button
                      content="Decontaminate"
                      ml={0.5}
                      onClick={() =>
                        act('perform_decontamination', { patient_id: c.patient_id })
                      }
                    />
                    <Button
                      color="bad"
                      content="Quarantine"
                      ml={0.5}
                      onClick={() =>
                        act('quarantine_patient', { patient_id: c.patient_id, duration: 120 })
                      }
                    />
                  </Box>
                </LabeledList.Item>
              ))}
            </LabeledList>
          )}
        </Section>
        <Section title="Quarantine">
          {quarantine_list.length === 0 ? (
            <LabeledList.Item label="None">No patients in quarantine.</LabeledList.Item>
          ) : (
            <LabeledList>
              {quarantine_list.map((c) => (
                <LabeledList.Item key={c.patient_id} label={c.patient_name}>
                  {c.condition_label} ({c.area})
                  <Button
                    content="Release"
                    ml={1}
                    onClick={() =>
                      act('release_from_quarantine', { patient_id: c.patient_id })
                    }
                  />
                </LabeledList.Item>
              ))}
            </LabeledList>
          )}
        </Section>
        <Section title="Psychological Evaluations">
          {evaluations.length === 0 ? (
            <LabeledList.Item label="None">No evaluations recorded.</LabeledList.Item>
          ) : (
            <LabeledList>
              {evaluations.map((e) => (
                <LabeledList.Item key={e.eval_id} label={e.patient_name}>
                  {e.eval_type} - {e.evaluator_name} - sanity {e.sanity_score} / exposure{' '}
                  {e.exposure_text}
                  {e.status === 2 ? (
                    <Box>
                      Findings: {e.findings} | Recommendations: {e.recommendations} | Amnestic:{' '}
                      {e.amnestic_recommended}
                    </Box>
                  ) : (
                    <Button
                      content="Complete Evaluation"
                      ml={1}
                      onClick={() =>
                        act('complete_evaluation', {
                          eval_id: e.eval_id,
                          findings: 'No acute findings.',
                          recommendations: 'No action required.',
                          amnestic: 'None',
                        })
                      }
                    />
                  )}
                </LabeledList.Item>
              ))}
            </LabeledList>
          )}
        </Section>
        <Section title="SCP Exposure Records">
          {exposure_records.length === 0 ? (
            <LabeledList.Item label="None">No exposure records.</LabeledList.Item>
          ) : (
            <LabeledList>
              {exposure_records.map((r) => (
                <LabeledList.Item key={r.record_id} label={r.person_name}>
                  SCP-{r.scp_encountered} / {r.exposure_type} - {r.symptoms}
                  {r.treated ? (
                    <Box>
                      Treated: {r.treatment}
                    </Box>
                  ) : (
                    <Button
                      content="Treat Exposure"
                      ml={1}
                      onClick={() =>
                        act('treat_exposure', {
                          record_id: r.record_id,
                          treatment: 'Amnestic treatment',
                        })
                      }
                    />
                  )}
                </LabeledList.Item>
              ))}
            </LabeledList>
          )}
        </Section>
        <Section title="Recent Treatment Log">
          {treatment_log.length === 0 ? (
            <LabeledList.Item label="None">No completed cases yet.</LabeledList.Item>
          ) : (
            <LabeledList>
              {treatment_log.map((c) => (
                <LabeledList.Item key={c.patient_id} label={c.patient_name}>
                  {c.diagnosis || c.condition_label} ({c.status_name})
                </LabeledList.Item>
              ))}
            </LabeledList>
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};

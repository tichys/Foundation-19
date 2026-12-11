import { useBackend } from '../backend';
import { Box, Button } from '../components';
import { Window } from '../layouts';

const P = {
  bg: '#f5f1e3',
  text: '#1a1a1a',
  dim: '#6b6250',
  border: '#c9c0a8',
  accent: '#7a5c2e',
  warning: '#8a1c1c',
  font: '"Times New Roman", Times, Georgia, serif',
};

const findPaperLink = (target) => {
  while (target && target !== document.body) {
    if (target.getAttribute && target.getAttribute('data-paper-act')) {
      return target;
    }
    target = target.parentElement;
  }
  return null;
};

// Computes the 1-based occurrence index of `link` among all spans sharing
// its data-paper-act value, walking the full document in DOM order. The
// backend uses this index to find the same span inside the raw HTML string.
const computeInteractiveIndex = (link) => {
  const act = link.getAttribute('data-paper-act');
  const selector = `[data-paper-act='${act}']`;
  const all = document.querySelectorAll(selector);
  for (let i = 0; i < all.length; i++) {
    if (all[i] === link) {
      return i + 1;
    }
  }
  return null;
};

const handlePaperClick = (act, event) => {
  const link = findPaperLink(event.target);
  if (!link) {
    return;
  }
  event.preventDefault();
  const linkAct = link.getAttribute('data-paper-act');
  if (linkAct === 'write') {
    act('write', { field: link.getAttribute('data-paper-field') });
  } else if (linkAct === 'check') {
    const index = computeInteractiveIndex(link);
    if (index) {
      act('check', { index });
    }
  } else if (linkAct === 'circle') {
    const index = computeInteractiveIndex(link);
    if (index) {
      act('circle', { index });
    }
  } else if (linkAct === 'redact') {
    const idx = parseInt(link.getAttribute('data-index'), 10);
    if (!isNaN(idx)) {
      act('redact', { index: idx });
    }
  }
};

export const Paper = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    name,
    content_html,
    info_links,
    stamps,
    language,
    has_content,
    editable,
    can_read,
    can_change_language,
    no_language,
    unknown_language,
    free_space,
    has_pen,
    redact_mode,
    redact_charges,
  } = data;

  return (
    <Window width={700} height={700} title={name || 'Paper'}>
      <Window.Content scrollable>
        <Box style={{
          background: P.bg,
          color: P.text,
          fontFamily: P.font,
          minHeight: '100%',
          padding: '24px 28px',
          border: '1px solid ' + P.border,
        }}>
          {!can_read ? (
            <Box mb={1} style={{ color: P.warning, fontStyle: 'italic' }}>
              The paper is too far away or you can't read.
            </Box>
          ) : null}

          {unknown_language ? (
            <Box mb={1} style={{ color: P.warning, fontStyle: 'italic' }}>
              The paper is written in a language you don't understand.
            </Box>
          ) : null}

          {!unknown_language && editable && has_content ? (
            <Box mb={1} style={{ color: P.dim, fontStyle: 'italic' }}>
              The paper is written in {language}.
            </Box>
          ) : null}

          {!unknown_language && editable && !has_content && can_change_language ? (
            <Box mb={1} style={{ color: P.dim, fontStyle: 'italic' }}>
              You are writing in{' '}
              <Button
                color="transparent"
                content={language}
                onClick={() => act('change_language')}
                style={{
                  color: P.accent,
                  fontFamily: P.font,
                  padding: 0,
                  background: 'transparent',
                  textDecoration: 'underline',
                }} />.
            </Box>
          ) : null}

          {no_language ? (
            <Box mb={1} style={{ color: P.warning, fontStyle: 'italic' }}>
              You can't write without knowing a language.
            </Box>
          ) : null}

          {!unknown_language && !editable && has_content ? (
            <Box mb={1} style={{ color: P.dim, fontStyle: 'italic' }}>
              The paper is written in {language}.
            </Box>
          ) : null}

          <Box mt={1} mb={2} style={{ borderTop: '1px solid ' + P.border }} />

          {redact_mode ? (
            <Box mb={1} style={{ color: P.warning, fontWeight: 'bold' }}>
              REDACTION MODE — click any word to permanently black it out (
              {redact_charges} charges left)
            </Box>
          ) : null}

          <Box
            onClick={(event) => handlePaperClick(act, event)}
            style={{ fontSize: '15px', lineHeight: '1.55', wordBreak: 'break-word' }}>
            <div dangerouslySetInnerHTML={{ __html: content_html || info_links || '' }} />
            {editable && !unknown_language && !has_content ? (
              // Blank sheet: give an explicit, visible click target that
              // appends to the end of the page. The tiny generated "write"
              // link is easy to miss on an otherwise empty page.
              <div
                data-paper-act="write"
                data-paper-field="end"
                style={{
                  marginTop: '10px',
                  cursor: 'pointer',
                  color: P.dim,
                  fontStyle: 'italic',
                }}>
                __ Click here to begin writing __
              </div>
            ) : null}
          </Box>

          {stamps ? (
            <Box
              mt={2}
              style={{ borderTop: '1px solid ' + P.border, paddingTop: '10px' }}
              dangerouslySetInnerHTML={{ __html: stamps }} />
          ) : null}

          {editable && !has_pen ? (
            <Box mt={2} style={{ color: P.dim, fontSize: '11px', fontStyle: 'italic' }}>
              You need a pen to write.
            </Box>
          ) : null}

          <Box mt={2} style={{ color: P.dim, fontSize: '11px' }}>
            {free_space} characters remaining
          </Box>
        </Box>
      </Window.Content>
    </Window>
  );
};

/**
 * Reads Claude Messages API response bodies.
 * A response can start with thinking blocks, so text is selected by block type, not by position.
 *
 * @author Elaro Team
 * @since v3.1.0 (Spring '26)
 * @group Utilities
 */
public inherited sharing class ElaroClaudeResponse {

    private static final String TEXT_BLOCK = 'text';

    /**
     * Joins the text blocks of a response, skipping every other block type.
     *
     * @param responseBody JSON body returned by the Messages API
     * @return The response text, or null when the response has no text block
     * @throws JSONException When the body is not valid JSON
     */
    public static String getText(String responseBody) {
        Map<String, Object> response = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
        List<Object> content = (List<Object>) response.get('content');
        List<String> texts = new List<String>();

        for (Object item : content ?? new List<Object>()) {
            Map<String, Object> block = (Map<String, Object>) item;
            if (block.get('type') == TEXT_BLOCK) {
                texts.add((String) block.get('text'));
            }
        }

        return texts.isEmpty() ? null : String.join(texts, '');
    }
}

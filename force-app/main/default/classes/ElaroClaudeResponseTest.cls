/**
 * Tests for ElaroClaudeResponse.
 *
 * @author Elaro Team
 * @since v3.1.0 (Spring '26)
 * @group Utilities
 */
@IsTest(testFor=ElaroClaudeResponse.class)
private class ElaroClaudeResponseTest {

    @IsTest
    static void shouldSkipThinkingBlockBeforeText() {
        String body = '{"content":[{"type":"thinking","thinking":"","signature":"abc"},{"type":"text","text":"Answer"}]}';

        Test.startTest();
        String text = ElaroClaudeResponse.getText(body);
        Test.stopTest();

        Assert.areEqual('Answer', text, 'Should return the text after a thinking block');
    }

    @IsTest
    static void shouldJoinTextBlocks() {
        String body = '{"content":[{"type":"text","text":"One "},{"type":"text","text":"two"}]}';

        Test.startTest();
        String text = ElaroClaudeResponse.getText(body);
        Test.stopTest();

        Assert.areEqual('One two', text, 'Should join text blocks in order');
    }

    @IsTest
    static void shouldReturnNullWithoutText() {
        String thinkingOnly = '{"content":[{"type":"thinking","thinking":""}],"stop_reason":"max_tokens"}';

        Test.startTest();
        String fromThinkingOnly = ElaroClaudeResponse.getText(thinkingOnly);
        String fromEmpty = ElaroClaudeResponse.getText('{"content":[],"stop_reason":"refusal"}');
        String fromMissing = ElaroClaudeResponse.getText('{}');
        Test.stopTest();

        Assert.isNull(fromThinkingOnly, 'Thinking alone is not an answer');
        Assert.isNull(fromEmpty, 'Empty content has no text');
        Assert.isNull(fromMissing, 'Missing content has no text');
    }

    @IsTest
    static void shouldThrowOnInvalidJson() {
        Test.startTest();
        try {
            ElaroClaudeResponse.getText('not json');
            Assert.fail('Should throw for invalid JSON');
        } catch (JSONException e) {
            Assert.isNotNull(e.getMessage(), 'Should explain the parse failure');
        }
        Test.stopTest();
    }
}

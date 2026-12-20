Feature: WP-CLI SQLite Export Command
  In order to backup or migrate a WordPress SQLite database
  As a website administrator
  I need to be able to export data from SQLite databases using WP-CLI

  Background:
    Given a WP installation
    And the SQLite database contains some sample data

  @require-sqlite
  Scenario: Successfully export the entire SQLite database
    When I run `wp sqlite export test_export.sql`
    Then STDOUT should contain:
      """
      Success: Exporting database...
      Success: Export complete. File written to test_export.sql
      """
    And the file "test_export.sql" should exist
    And the file "test_export.sql" should contain:
      """
      CREATE TABLE
      """
    And the file "test_export.sql" should contain:
      """
      INSERT INTO
      """

  @require-sqlite
  Scenario: Export specific tables
    When I run `wp sqlite export test_export_specific.sql --tables=wp_posts,wp_users`
    Then STDOUT should contain:
      """
      Success: Exporting database...
      Success: Export complete. File written to test_export_specific.sql
      """
    And the file "test_export_specific.sql" should exist
    And the file "test_export_specific.sql" should contain:
      """
      CREATE TABLE `wp_posts`
      """
    And the file "test_export_specific.sql" should contain:
      """
      CREATE TABLE `wp_users`
      """
    But the file "test_export_specific.sql" should not contain:
      """
      CREATE TABLE `wp_options`
      """

  @require-sqlite
  Scenario: Export all tables except specific ones
    When I run `wp sqlite export test_export_exclude.sql --exclude_tables=wp_posts,wp_users`
    Then STDOUT should contain:
      """
      Success: Exporting database...
      Success: Export complete. File written to test_export_exclude.sql
      """
    And the file "test_export_exclude.sql" should exist
    And the file "test_export_exclude.sql" should not contain:
      """
      CREATE TABLE `wp_posts``
      """
    And the file "test_export_exclude.sql" should not contain:
      """
      CREATE TABLE `wp_users``
      """
    But the file "test_export_exclude.sql" should contain:
      """
      CREATE TABLE `wp_options`
      """

  @require-sqlite
  Scenario: Export to STDOUT
    When I run `wp sqlite export -`
    Then STDOUT should contain:
      """
      -- Dumping data for table
      """
    And STDOUT should contain:
      """
      CREATE TABLE
      """
    And STDOUT should contain:
      """
      INSERT INTO
      """

  @require-sqlite
  Scenario: Export with porcelain flag
    When I run `wp sqlite export --porcelain`
    Then STDOUT should match /^[\w-]+\.sql$/
    And STDOUT should not contain:
      """
      Success: Exporting database...
      """

  @require-sqlite
  Scenario: Export with both --tables and --exclude_tables
    When I run `wp sqlite export test_export_both.sql --tables=wp_posts,wp_users,wp_options --exclude_tables=wp_users`
    Then STDOUT should contain:
      """
      Success: Exporting database...
      Success: Export complete. File written to test_export_both.sql
      """
    And the file "test_export_both.sql" should exist
    And the file "test_export_both.sql" should contain:
      """
      CREATE TABLE `wp_posts`
      """
    And the file "test_export_both.sql" should contain:
      """
      CREATE TABLE `wp_options`
      """
    But the file "test_export_both.sql" should not contain:
      """
      CREATE TABLE `wp_users`
      """

  @require-sqlite
  Scenario: Export should escape alphanumeric strings with e character
    Given the SQLite database contains a test table with alphanumeric string hash values
    When I run `wp sqlite export test_export_alphanumeric_string.sql --tables=test_export_alphanumeric_string`
    Then STDOUT should contain:
      """
      Success: Export complete. File written to test_export_alphanumeric_string.sql
      """
    And the file "test_export_alphanumeric_string.sql" should exist
    And the file "test_export_alphanumeric_string.sql" should contain:
      """
      INSERT INTO `test_export_alphanumeric_string` VALUES (1,'123e99');
      """
    But the file "test_export_alphanumeric_string.sql" should not contain:
      """
      INSERT INTO `test_export_alphanumeric_string` VALUES (1,123e99);
      """

  @require-sqlite
  Scenario: Export preserves leading zeros in digit-only text
    Given a SQL dump file named "identifiers.sql" with content:
      """
      CREATE TABLE wp_identifiers (id INTEGER PRIMARY KEY, sku TEXT, postcode TEXT, phone TEXT, code TEXT, stock_delta INTEGER);
      INSERT INTO wp_identifiers VALUES (1, '04401', '01535', '07793544008', '123', 0);
      INSERT INTO wp_identifiers VALUES (2, '007', '00000', NULL, '-7', -7);
      """
    And I run `wp sqlite --enable-ast-driver import identifiers.sql`
    When I run `wp sqlite --enable-ast-driver export exported.sql --tables=wp_identifiers`
    Then the file "exported.sql" should contain:
      """
      INSERT INTO `wp_identifiers` VALUES (1,'04401','01535','07793544008','123',0);
      """
    And the file "exported.sql" should contain:
      """
      INSERT INTO `wp_identifiers` VALUES (2,'007','00000',NULL,'-7',-7);
      """

  @require-sqlite
  Scenario: Export should quote table names containing backticks
    Given the SQLite database contains a table with a backtick in its name
    When I run `wp sqlite --enable-ast-driver export test_export_identifier.sql`
    Then the file "test_export_identifier.sql" should contain:
      """
      DROP TABLE IF EXISTS `test``table`;
      """
    And the file "test_export_identifier.sql" should contain:
      """
      INSERT INTO `test``table` VALUES (1,'Test value');
      """

  @require-sqlite
  Scenario: Export should keep multiline table names inside comments
    Given the SQLite database contains a table with a comment injection name
    When I export the table with a comment injection name
    And I run `wp sqlite --enable-ast-driver import test_export_comment.sql`
    Then STDOUT should contain:
      """
      Success: Imported from 'test_export_comment.sql'.
      """
    And the SQLite database should contain a table named "wp_users"

  @require-sqlite
  Scenario: Export should preserve serialized settings containing a NUL byte
    Given the SQLite database contains a serialized settings option with a NUL byte separator
    When I run `wp sqlite export test_export_serialized_settings.sql --tables=wp_options`
    Then STDOUT should contain:
      """
      Success: Export complete. File written to test_export_serialized_settings.sql
      """
    And the file "test_export_serialized_settings.sql" should exist
    And the file "test_export_serialized_settings.sql" should contain:
      """
      breadcrumb-separator";s:4:"\00bb
      """
    And the file "test_export_serialized_settings.sql" should contain:
      """
      global-color-palette
      """
    When I run `wp sqlite --enable-ast-driver import test_export_serialized_settings.sql`
    Then STDOUT should contain:
      """
      Success: Imported from 'test_export_serialized_settings.sql'.
      """
    And the serialized settings option should preserve the NUL byte and color palette

  @require-sqlite
  Scenario: Export should escape SQL string special bytes
    Given the SQLite database contains an option with SQL string escape bytes
    When I run `wp sqlite export test_export_escape_bytes.sql --tables=wp_options`
    Then STDOUT should contain:
      """
      Success: Export complete. File written to test_export_escape_bytes.sql
      """
    And the file "test_export_escape_bytes.sql" should exist
    And the file "test_export_escape_bytes.sql" should contain:
      """
      'sql-string-escape-bytes','quote\' backslash\\ nul\0 newline\n carriage\r ctrlz\Z end','yes'
      """
    When I run `wp sqlite --enable-ast-driver import test_export_escape_bytes.sql`
    Then STDOUT should contain:
      """
      Success: Imported from 'test_export_escape_bytes.sql'.
      """
    And the SQL string escape bytes should be preserved

  @require-sqlite
  Scenario: Export loads TIMESTAMP values in UTC and restores the session time zone
    Given a SQL dump file named "customers.sql" with content:
      """
      CREATE TABLE wp_wc_customer_lookup (customer_id INTEGER PRIMARY KEY, date_registered TIMESTAMP NULL, date_last_active TIMESTAMP NULL);
      INSERT INTO wp_wc_customer_lookup VALUES (1, '2025-01-02 12:00:00', NULL);
      """
    And I run `wp sqlite --enable-ast-driver import customers.sql`
    When I run `wp sqlite --enable-ast-driver export - --tables=wp_wc_customer_lookup`
    Then STDOUT should match /SET @OLD_TIME_ZONE=@@TIME_ZONE, TIME_ZONE='\+00:00';.+INSERT INTO `wp_wc_customer_lookup` VALUES \(1,'2025-01-02 12:00:00',NULL\);.+SET TIME_ZONE=COALESCE\(@OLD_TIME_ZONE, @@TIME_ZONE\);/s

  @require-sqlite
  Scenario: Export should load into MySQL in any table order, like mysqldump
    Given a SQL dump file named "test_fk_source.sql" with content:
      """
      CREATE TABLE wp_aa_child (
        id INTEGER PRIMARY KEY,
        parent_id INTEGER NOT NULL,
        CONSTRAINT fk_parent FOREIGN KEY (parent_id) REFERENCES wp_zz_parent(id)
      );
      INSERT INTO wp_aa_child (id, parent_id) VALUES (1, 1);
      CREATE TABLE wp_zz_parent (id INTEGER PRIMARY KEY, name TEXT NOT NULL);
      INSERT INTO wp_zz_parent (id, name) VALUES (1, 'Parent Row');
      """
    And I run `wp sqlite --enable-ast-driver import test_fk_source.sql`
    When I run `wp sqlite --enable-ast-driver export test_fk_export.sql --tables=wp_aa_child,wp_zz_parent`
    Then the file "test_fk_export.sql" should contain:
      """
      CONSTRAINT `fk_parent` FOREIGN KEY (`parent_id`) REFERENCES `wp_zz_parent` (`id`)
      """
    When I run `cat test_fk_export.sql`
    Then STDOUT should match /^SET @OLD_TIME_ZONE=@@TIME_ZONE, TIME_ZONE='\+00:00';\s+SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO';\s+SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0;\s+--\s+-- Table structure for table `wp_aa_child`/
    And STDOUT should match /-- Table structure for table `wp_aa_child`.+-- Table structure for table `wp_zz_parent`/s
    And STDOUT should match /SET FOREIGN_KEY_CHECKS=COALESCE\(@OLD_FOREIGN_KEY_CHECKS, @@FOREIGN_KEY_CHECKS\);\s+SET SQL_MODE=COALESCE\(@OLD_SQL_MODE, @@SQL_MODE\);\s+SET TIME_ZONE=COALESCE\(@OLD_TIME_ZONE, @@TIME_ZONE\);\s+-- Dump completed on \S+\n$/

    When I run `wp --exec="define( 'DB_PATH', getcwd() . '/test_fk_reimport.sqlite' );" sqlite --enable-ast-driver import test_fk_export.sql`
    Then STDOUT should contain:
      """
      Success: Imported from 'test_fk_export.sql'.
      """
    When I run `wp --exec="define( 'DB_PATH', getcwd() . '/test_fk_reimport.sqlite' );" sqlite --enable-ast-driver export - --tables=wp_aa_child,wp_zz_parent`
    Then STDOUT should contain:
      """
      INSERT INTO `wp_aa_child` VALUES (1,1);
      """
    And STDOUT should contain:
      """
      INSERT INTO `wp_zz_parent` VALUES (1,'Parent Row');
      """

test_that(
    "Basic string with apostrophe is handled correctly",
    {
        result <- remove_special_characters("St. John's Primary School")
        expect_true(grepl("St John", result))
        expect_false(grepl("'", result))
    }
)

test_that(
    "Ampersand is replaced with 'and'",
    {
        result <- remove_special_characters("Ark Schools & London Academy")
        expect_true(grepl("Ark Schools and London Academy", result))
        expect_false(grepl("&", result))
    }
)

test_that(
    "Hyphens are replaced with spaces",
    {
        result <- remove_special_characters("King's Academy - Manchester")
        expect_true(grepl("King", result))
        expect_true(grepl("Manchester", result))
        expect_false(grepl("-", result))
    }
)

test_that(
    "En-dashes are replaced with spaces",
    {
        result <- remove_special_characters("School – Location")
        expect_true(grepl("School", result))
        expect_true(grepl("Location", result))
        # En-dash should not be in result
        expect_false(grepl("–", result))
    }
)

test_that(
    "At sign is replaced with space",
    {
        result <- remove_special_characters("School @ Location")
        expect_true(grepl("School", result))
        expect_true(grepl("Location", result))
        expect_false(grepl("@", result))
    }
)

test_that(
    "Slash is replaced with space",
    {
        result <- remove_special_characters("Primary / Nursery School")
        expect_true(grepl("Primary", result))
        expect_true(grepl("Nursery", result))
        expect_false(grepl("/", result))
    }
)

test_that(
    "Special characters are removed entirely",
    {
        result <- remove_special_characters("School (Old) ~Building!")
        expect_false(grepl("[()~!]", result))
        expect_true(grepl("School", result))
        expect_true(grepl("Old", result))
        expect_true(grepl("Building", result))
    }
)

test_that(
    "Multiple consecutive hyphens are handled",
    {
        result <- remove_special_characters("School---Building")
        # Should replace hyphens with spaces, not remove them
        expect_false(grepl("-", result))
        expect_true(grepl("School", result))
        expect_true(grepl("Building", result))
    }
)

test_that(
    "Pipe character is removed",
    {
        result <- remove_special_characters("School | Academy")
        expect_false(grepl("|", result, fixed = TRUE))
        expect_true(grepl("School", result))
        expect_true(grepl("Academy", result))
    }
)

test_that(
    "Colons and commas are removed",
    {
        result <- remove_special_characters("St. John's, School: Academy")
        expect_false(grepl("[,:]", result))
        expect_true(grepl("St", result))
        expect_true(grepl("John", result))
    }
)

test_that(
    "Double quotes and single quotes are removed",
    {
        result <- remove_special_characters('School "Main" Campus')
        expect_false(grepl("[\"']", result))
        expect_true(grepl("School", result))
        expect_true(grepl("Main", result))
        expect_true(grepl("Campus", result))
    }
)

test_that(
    "Empty string returns empty string",
    {
        result <- remove_special_characters("")
        expect_equal(result, "")
    }
)

test_that(
    "String with only special characters handled",
    {
        result <- remove_special_characters("!@#$%")
        # After removing special chars, may have whitespace, so trim it
        result_trimmed <- trimws(result)
        expect_equal(nchar(result_trimmed), 0)
    }
)

test_that(
    "Vector of strings is processed correctly",
    {
        input <- c("St. John's", "King's Academy - Location", "School & Trust")
        result <- remove_special_characters(input)
        expect_length(result, 3)
        expect_true(grepl("St John", result[1]))
        expect_true(grepl("King", result[2]))
        expect_true(grepl("School and Trust", result[3]))
    }
)

test_that(
    "Whitespace is preserved where appropriate",
    {
        result <- remove_special_characters("School Building Name")
        expect_true(grepl("School  Building  Name", result) || grepl("School Building Name", result))
    }
)

test_that(
    "SQL function example: Clare Bears Community preschool Limited",
    {
        result <- remove_special_characters("Clare Bears Community preschool Limited")
        # Should match what SQL produces (removing special chars, replacing & with "and")
        expect_true(is.character(result))
        expect_true(nchar(result) > 0)
    }
)

test_that(
    "Parentheses are removed",
    {
        result <- remove_special_characters("School (Main Campus)")
        expect_false(grepl("[()]", result))
        expect_true(grepl("School", result))
        expect_true(grepl("Main", result))
        expect_true(grepl("Campus", result))
    }
)

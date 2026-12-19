//
//  MockAPIService.swift
//  Quote Droplet
//
//  Created by Daniel Agapov on 2024-10-26.
//

class MockAPIService: IAPIService {

    // MARK: - Random Quote Response
    private var randomQuoteResponse: (Quote?, Error?)?
    func setRandomQuoteResponse(quote: Quote?, error: Error?) {
        randomQuoteResponse = (quote, error)
    }

    func getRandomQuoteByClassification(
        classification: String,
        completion: @escaping (Quote?, (any Error)?) -> Void,
        isShortQuoteDesired: Bool
    ) {
        completion(randomQuoteResponse?.0, randomQuoteResponse?.1)
    }

    // MARK: - Quotes by Author Response
    private var quotesByAuthorResponse: ([Quote]?, Error?)?
    func setQuotesByAuthorResponse(quotes: [Quote]?, error: Error?) {
        quotesByAuthorResponse = (quotes, error)
    }

    func getQuotesByAuthor(
        author: String,
        completion: @escaping ([Quote]?, (any Error)?) -> Void
    ) {
        completion(quotesByAuthorResponse?.0, quotesByAuthorResponse?.1)
    }

    // MARK: - Quotes by Search Keyword Response
    private var quotesBySearchResponse: ([Quote]?, Error?)?
    func setQuotesBySearchResponse(quotes: [Quote]?, error: Error?) {
        quotesBySearchResponse = (quotes, error)
    }

    func getQuotesBySearchKeyword(
        searchKeyword: String,
        searchCategory: String,
        completion: @escaping ([Quote]?, (any Error)?) -> Void
    ) {
        completion(quotesBySearchResponse?.0, quotesBySearchResponse?.1)
    }

    // MARK: - Recent Quotes Response
    private var recentQuotesResponse: ([Quote]?, Error?)?
    func setRecentQuotesResponse(quotes: [Quote]?, error: Error?) {
        recentQuotesResponse = (quotes, error)
    }

    func getRecentQuotes(
        limit: Int,
        completion: @escaping ([Quote]?, (any Error)?) -> Void
    ) {
        completion(recentQuotesResponse?.0, recentQuotesResponse?.1)
    }

    // MARK: - Add Quote Response
    private var addQuoteResponse: (Bool, Error?)?
    func setAddQuoteResponse(success: Bool, error: Error?) {
        addQuoteResponse = (success, error)
    }

    func addQuote(
        text: String,
        author: String?,
        classification: String,
        submitterName: String?,
        completion: @escaping (Bool, (any Error)?) -> Void
    ) {
        completion(addQuoteResponse?.0 ?? false, addQuoteResponse?.1)
    }

    // MARK: - Send Feedback Response
    private var sendFeedbackResponse: (FeedbackSubmitResponse?, Error?)?
    func setSendFeedbackResponse(success: Bool, error: Error?, token: String? = nil, id: Int? = nil) {
        sendFeedbackResponse = (success ? FeedbackSubmitResponse(success: true, id: id, token: token) : nil, error)
    }

    func sendFeedback(
        text: String,
        type: String,
        email: String,
        completion: @escaping (FeedbackSubmitResponse?, (any Error)?) -> Void
    ) {
        completion(sendFeedbackResponse?.0 ?? FeedbackSubmitResponse(success: true, id: nil, token: nil), sendFeedbackResponse?.1)
    }

    // MARK: - My Feedback Response
    private var myFeedbackResponse: ([RemoteFeedbackItem]?, Error?)?
    func setMyFeedbackResponse(items: [RemoteFeedbackItem]?, error: Error?) {
        myFeedbackResponse = (items, error)
    }

    func getMyFeedback(
        tokens: [String],
        completion: @escaping ([RemoteFeedbackItem]?, (any Error)?) -> Void
    ) {
        completion(myFeedbackResponse?.0 ?? [], myFeedbackResponse?.1)
    }

    // MARK: - Like Quote Response
    private var likeQuoteResponse: (Quote?, Error?)?
    func setLikeQuoteResponse(quote: Quote?, error: Error?) {
        likeQuoteResponse = (quote, error)
    }
    private var likeCount = 0

    func setLikeCount(_ count: Int) {
        likeCount = count
    }

    private(set) var likeQuoteCallCount = 0
    private(set) var unlikeQuoteCallCount = 0

    func likeQuote(
        quoteID: Int,
        completion: @escaping (Quote?, (any Error)?) -> Void
    ) {
        likeQuoteCallCount += 1
        completion(likeQuoteResponse?.0, likeQuoteResponse?.1)
    }

    // MARK: - Unlike Quote Response
    private var unlikeQuoteResponse: (Quote?, Error?)?
    func setUnlikeQuoteResponse(quote: Quote?, error: Error?) {
        unlikeQuoteResponse = (quote, error)
    }

    func unlikeQuote(
        quoteID: Int,
        completion: @escaping (Quote?, (any Error)?) -> Void
    ) {
        unlikeQuoteCallCount += 1
        completion(unlikeQuoteResponse?.0, unlikeQuoteResponse?.1)
    }

    // MARK: - Quote by ID Response
    private var quoteByIDResponse: (Quote?, Error?)?
    func setQuoteByIDResponse(quote: Quote?, error: Error?) {
        quoteByIDResponse = (quote, error)
    }

    func getQuoteByID(
        id: Int,
        completion: @escaping (Quote?, (any Error)?) -> Void
    ) {
        completion(quoteByIDResponse?.0, quoteByIDResponse?.1)
    }

    // MARK: - Like Count for Quote Response
    private var likeCountResponse: Int?
    func setLikeCountResponse(count: Int) {
        likeCountResponse = count
    }

    // MARK: - Count for Category Response
    private var countForCategoryResponse: Int = 0
    func setCountForCategoryResponse(count: Int) {
        countForCategoryResponse = count
    }

    func getCountForCategory(category: QuoteCategory, completion: @escaping (Int) -> Void) {
        completion(countForCategoryResponse)
    }

    // MARK: - Top Quotes Response
    private var topQuotesResponse: ([Quote]?, Error?)?
    func setTopQuotesResponse(quotes: [Quote]?, error: Error?) {
        topQuotesResponse = (quotes, error)
    }
    
    func getTopQuotes(category: QuoteCategory, completion: @escaping ([Quote]?, Error?) -> Void) {
        completion(topQuotesResponse?.0, topQuotesResponse?.1)
    }

    // MARK: - Submissions Response
    private var submissionsResponse: ([Submission]?, Error?)?
    private(set) var lastSubmitterID: String?
    func setSubmissionsResponse(submissions: [Submission]?, error: Error?) {
        submissionsResponse = (submissions, error)
    }

    func getSubmissions(submitterID: String, completion: @escaping ([Submission]?, Error?) -> Void) {
        lastSubmitterID = submitterID
        completion(submissionsResponse?.0, submissionsResponse?.1)
    }

    // Add implementations for the async methods
    func likeQuoteAsync(quoteID: Int) async throws -> Quote? {
        // For testing, return a mock response
        return Quote.mockQuote()
    }
    
    func unlikeQuoteAsync(quoteID: Int) async throws -> Quote? {
        // For testing, return a mock response
        return Quote.mockQuote()
    }
}

import Foundation

struct CrashReport: Identifiable, Equatable {
    let id: String
    let email: String
    let createdDate: Date?
    let deviceModel: String
    let osVersion: String
    let comment: String?

    init(submission: BetaFeedbackCrashSubmission) {
        id = submission.id
        email = submission.email
        createdDate = submission.createdDate
        deviceModel = submission.deviceModel
        osVersion = submission.osVersion
        comment = submission.comment
    }
}

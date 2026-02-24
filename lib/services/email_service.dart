import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import '../config/email_config.dart';

class EmailService {
  // Gmail SMTP configuration
  static final String _email = EmailConfig.senderEmail;
  static final String _password = EmailConfig.senderPassword;

  static Future<bool> sendWelcomeEmail({
    required String toEmail,
    required String name,
    required String studentId,
    required String course,
  }) async {
    try {
      // Create SMTP server
      final smtpServer = gmail(_email, _password);

      // Create message
      final message = Message()
        ..from = Address(_email, EmailConfig.senderName)
        ..recipients.add(toEmail)
        ..subject = 'Welcome to SFMA - Registration Successful!'
        ..html = '''
          <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
            <div style="background-color: #f8f9fa; padding: 20px; border-radius: 10px; text-align: center;">
              <h1 style="color: #e91e63; margin-bottom: 20px;">🎉 Welcome to SFMA!</h1>
              <p style="font-size: 18px; color: #333; margin-bottom: 20px;">
                Hi <strong>$name</strong>, your registration has been successful!
              </p>
            </div>
            
            <div style="background-color: white; padding: 20px; border-radius: 10px; margin-top: 20px; box-shadow: 0 2px 10px rgba(0,0,0,0.1);">
              <h2 style="color: #333; margin-bottom: 15px;">Your Account Details:</h2>
              <table style="width: 100%; border-collapse: collapse;">
                <tr>
                  <td style="padding: 8px 0; border-bottom: 1px solid #eee;"><strong>Name:</strong></td>
                  <td style="padding: 8px 0; border-bottom: 1px solid #eee;">$name</td>
                </tr>
                <tr>
                  <td style="padding: 8px 0; border-bottom: 1px solid #eee;"><strong>Student ID:</strong></td>
                  <td style="padding: 8px 0; border-bottom: 1px solid #eee;">$studentId</td>
                </tr>
                <tr>
                  <td style="padding: 8px 0; border-bottom: 1px solid #eee;"><strong>Course:</strong></td>
                  <td style="padding: 8px 0; border-bottom: 1px solid #eee;">$course</td>
                </tr>
                <tr>
                  <td style="padding: 8px 0; border-bottom: 1px solid #eee;"><strong>Email:</strong></td>
                  <td style="padding: 8px 0; border-bottom: 1px solid #eee;">$toEmail</td>
                </tr>
              </table>
            </div>
            
            <div style="background-color: #e8f5e8; padding: 20px; border-radius: 10px; margin-top: 20px;">
              <h3 style="color: #2e7d32; margin-bottom: 15px;">🚀 What's Next?</h3>
              <ul style="color: #333; line-height: 1.6;">
                <li>Complete your onboarding process</li>
                <li>Start tracking your fitness activities</li>
                <li>Join challenges and earn points</li>
                <li>Redeem rewards with your earned points</li>
                <li>Connect with other students on the leaderboard</li>
              </ul>
            </div>
            
            <div style="text-align: center; margin-top: 30px; color: #666; font-size: 14px;">
              <p>Get ready to be fit and healthy!</p>
              <p>If you have any questions, please don't hesitate to contact us.</p>
            </div>
          </div>
        ''';

      // Send message
      final sendReport = await send(message, smtpServer);
      print('Welcome email sent successfully to $toEmail');
      print('Message sent: ' + sendReport.toString());
      return true;
    } catch (e) {
      print('Error sending welcome email: $e');
      return false;
    }
  }

} 
